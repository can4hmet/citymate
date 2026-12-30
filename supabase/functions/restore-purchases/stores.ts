import { Buffer } from "node:buffer";
import {
  AppStoreServerAPIClient,
  Environment,
  SignedDataVerifier,
} from "npm:@apple/app-store-server-library@4.0.0";
import { JWT } from "npm:google-auth-library@11.4.1";
import type { Store, Verifier } from "./handler.ts";
import { appleReceipt, verifyPlayChain } from "./receipts.ts";

const app = "com.citymate.citymate";
type ReadEnv = (name: string) => string | undefined;

export function configuredStore(name: Store, read: ReadEnv): Verifier | null {
  const environment = read("CITYMATE_STORE_ENV");
  if (environment !== "production" && environment !== "sandbox") return null;
  const sandbox = environment === "sandbox";
  const products = read("CITYMATE_" + name.toUpperCase() + "_PRODUCTS")
    ?.split(",").map((s) => s.trim());
  if (
    !products?.length || products.length > 5 || products.some((s) => !/^[\w.-]{1,150}$/.test(s))
  ) return null;
  if (name === "google") {
    const credential = read("CITYMATE_GOOGLE_SERVICE_ACCOUNT");
    if (!credential) return null;
    const { client_email, private_key } = JSON.parse(credential);
    if (!client_email || !private_key) return null;
    const client = new JWT({
      email: client_email,
      key: private_key,
      scopes: ["https://www.googleapis.com/auth/androidpublisher"],
    });
    return {
      products,
      async lookup(token) {
        // subscriptionsv2 is scoped to this app. Never use a client-provided
        // package, product, expiry, account ID or URL to authorize a grant.
        const { access_token } = await client.authorize();
        if (!access_token) throw new Error("Store unavailable");
        const timeout = AbortSignal.timeout(12000);
        return verifyPlayChain(
          token,
          async (purchaseToken) => {
            const url =
              "https://androidpublisher.googleapis.com/androidpublisher/v3/applications/" +
              app + "/purchases/subscriptionsv2/tokens/" + encodeURIComponent(purchaseToken);
            const result = await fetch(url, {
              headers: { Authorization: "Bearer " + access_token },
              redirect: "error",
              signal: timeout,
            });
            if (result.status === 404 || result.status === 410) return null;
            if (!result.ok) throw new Error("Store unavailable");
            return await result.json();
          },
          products,
          sandbox,
          Date.now(),
        );
      },
    };
  }

  const key = read("CITYMATE_APPLE_SIGNING_KEY");
  const keyId = read("CITYMATE_APPLE_KEY_ID");
  const issuer = read("CITYMATE_APPLE_ISSUER_ID");
  const appId = Number(read("CITYMATE_APPLE_APP_ID"));
  const roots = read("CITYMATE_APPLE_ROOTS_BASE64");
  if (!key || !keyId || !issuer || !roots || !Number.isSafeInteger(appId) || appId <= 0) {
    return null;
  }
  const mode = sandbox ? Environment.SANDBOX : Environment.PRODUCTION;
  const client = new AppStoreServerAPIClient(key, keyId, issuer, app, mode);
  const verifier = new SignedDataVerifier(
    roots.split(",").map((s) => Buffer.from(s.trim(), "base64")),
    true,
    mode,
    app,
    appId,
  );
  return {
    products,
    async lookup(id) {
      const data = await client.getAllSubscriptionStatuses(id);
      if (
        data.bundleId !== app || data.environment !== mode ||
        (!sandbox && data.appAppleId !== appId)
      ) return null;
      for (const group of data.data ?? []) {
        for (const entry of group.lastTransactions ?? []) {
          if (entry.originalTransactionId !== id || !entry.signedTransactionInfo) continue;
          const tx = await verifier.verifyAndDecodeTransaction(entry.signedTransactionInfo);
          return appleReceipt(id, entry.status, tx, products, Date.now());
        }
      }
      return null;
    },
  };
}
