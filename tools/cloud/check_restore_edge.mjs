// Invoked with disposable fixtures from check_restore_edge.py. No store network.
import { readFileSync } from "node:fs";
import { restorePurchases } from "../../supabase/functions/restore-purchases/handler.ts";
import {
  appleReceipt,
  verifyPlayChain,
} from "../../supabase/functions/restore-purchases/receipts.ts";

const { url, key, service, user, account, case: scenario } = JSON.parse(readFileSync(0, "utf8"));
function check(ok) {
  if (!ok) throw new Error("Unexpected restore outcome: " + scenario);
}
check(/^http:\/\/127\.0\.0\.1:\d+$/.test(url));
const config = { url, publicKey: key, serviceKey: service };
const products = ["monthly"];
const store = ["google", "replacement", "expired"].includes(scenario) ? "google" : "apple";
const oldPlay = "fixture-previous", newPlay = "fixture-replacement";
const longApple = "123456789", shortApple = "987654321";
const proof = store === "google"
  ? (scenario === "google" ? oldPlay : newPlay)
  : scenario === "revoked"
  ? shortApple
  : longApple;
const proofs = scenario === "mixed" ? [longApple, shortApple] : [proof, proof];
let lookups = 0;
const execute = restorePurchases({
  ...config,
  store: () => ({
    products,
    async lookup(id) {
      lookups++;
      if (scenario === "failed") throw new Error("simulated interruption");
      if (scenario === "empty") return null;
      // Fixed intervals across separate calls on this same disposable stack.
      const today = new Date().setUTCHours(0, 0, 0, 0);
      const day = 86400000;
      if (store === "google") {
        return verifyPlayChain(
          id,
          async (token) => {
            const replacement = token === newPlay;
            const expired = replacement && scenario === "expired";
            return {
              linkedPurchaseToken: replacement ? oldPlay : undefined,
              startTime: new Date(today - (replacement ? 6 : 31) * day).toISOString(),
              subscriptionState: expired
                ? "SUBSCRIPTION_STATE_EXPIRED"
                : "SUBSCRIPTION_STATE_ACTIVE",
              acknowledgementState: "ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED",
              lineItems: [{
                productId: "monthly",
                expiryTime: new Date(today + (expired ? -1 : replacement ? 7 : 27) * day)
                  .toISOString(),
              }],
              externalAccountIdentifiers: { obfuscatedExternalAccountId: account },
            };
          },
          products,
          false,
          Date.now(),
        );
      }
      const revoked = scenario === "revoked" || (scenario === "mixed" && id === longApple);
      return appleReceipt(
        id,
        revoked ? 5 : 1,
        {
          originalTransactionId: id,
          appAccountToken: account,
          type: "Auto-Renewable Subscription",
          inAppOwnershipType: "PURCHASED",
          productId: "monthly",
          purchaseDate: today - day,
          expiresDate: today + (id === longApple ? 29 : 5) * day,
          revocationDate: revoked ? today : undefined,
        },
        products,
        Date.now(),
      );
    },
  }),
});
const run = async (body, fn = execute, login = true) => {
  const result = await fn(
    new Request(url + "/functions/v1/restore-purchases", {
      method: "POST",
      body: JSON.stringify(body),
      headers: login ? { Authorization: "Bearer " + user } : {},
    }),
  );
  const data = await result.json();
  check(!JSON.stringify(data).includes(proof) && !JSON.stringify(data).includes(account));
  return data.result;
};
check(await run({ store }, execute, false) === "denied");
check(await run({ store, proofs: [proof], account_token: account }) === "invalid");
check(await run({ store, proofs: Array(6).fill(proof) }) === "invalid");
check(await run({ store }, restorePurchases({ ...config, store: () => null })) === "unconfigured");
check(await run({ store }) === "ready" && lookups === 0);
const expected = {
  active: "restored",
  mixed: "restored",
  google: "restored",
  replacement: "restored",
  empty: "not_found",
  failed: "unavailable",
}[scenario] ?? scenario;
check(await run({ store, proofs }) === expected && lookups === new Set(proofs).size);
check(await run({ store, proofs: [proof] }) === "limited" && lookups === new Set(proofs).size);
