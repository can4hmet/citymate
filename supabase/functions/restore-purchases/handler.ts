import { accountReceipts, type Receipt } from "./receipts.ts";

export type Store = "google" | "apple";
export type Verifier = {
  products: string[];
  lookup(proof: string): Promise<Receipt | null>;
};
type Config = {
  url: string;
  publicKey: string;
  serviceKey: string;
  store(name: Store): Verifier | null;
};

function reply(result: string, status = 200, products?: string[]) {
  return Response.json({ result, products }, {
    status,
    headers: { "Cache-Control": "no-store" },
  });
}

async function fingerprint(value: string) {
  const hash = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(value));
  return Array.from(new Uint8Array(hash), (n) => n.toString(16).padStart(2, "0")).join("");
}

export function restorePurchases(config: Config, send: typeof fetch = fetch) {
  return async (req: Request): Promise<Response> => {
    try {
      if (req.method !== "POST") return reply("invalid", 405);
      const auth = req.headers.get("Authorization");
      if (!auth?.startsWith("Bearer ")) return reply("denied", 401);
      const input = await req.text();
      if (input.length > 22000) return reply("invalid", 400);
      const body = JSON.parse(input);
      const store = body?.store;
      if (
        (store !== "apple" && store !== "google") ||
        Object.keys(body).some((k) => k !== "store" && k !== "proofs")
      ) return reply("invalid", 400);
      const proofs = body.proofs;
      const pattern = store === "apple" ? /^[0-9]{1,24}$/ : /^[a-zA-Z0-9_.:~=-]{10,4096}$/;
      if (
        proofs !== undefined && (!Array.isArray(proofs) || !proofs.length || proofs.length > 5 ||
          proofs.some((p: unknown) => typeof p !== "string" || !pattern.test(p) || /^\.+$/.test(p)))
      ) {
        return reply("invalid", 400);
      }
      if (!config.url || !config.publicKey || !config.serviceKey) return reply("unconfigured");
      // User operations pass through PostgREST with the caller's JWT. Only the
      // final write, after a verified store response, uses service authority.
      const rpc = async (name: string, args?: object) => {
        const privileged = name === "apply_premium_restore";
        const key = privileged ? config.serviceKey : config.publicKey;
        const response = await send(config.url + "/rest/v1/rpc/" + name, {
          method: "POST",
          headers: {
            apikey: key,
            Authorization: privileged ? "Bearer " + key : auth!,
            "Content-Type": "application/json",
          },
          body: JSON.stringify(args ?? {}),
          signal: AbortSignal.timeout(8000),
          redirect: "error",
        });
        if (!response.ok) {
          if (response.status === 401 || response.status === 403) throw reply("denied", 403);
          throw reply("unavailable", 503);
        }
        return await response.json();
      };

      await rpc("get_premium_status");
      const verifier = config.store(store);
      if (!verifier) return reply("unconfigured");
      if (proofs === undefined) return reply("ready", 200, verifier.products);

      const attempt = await rpc("begin_premium_restore");
      if (attempt?.error === "limited") return reply("limited");
      if (!attempt?.attempt_id || !attempt?.account_token) return reply("denied", 403);
      const results = await Promise.allSettled(
        [...new Set<string>(proofs)].map((proof) => verifier.lookup(proof)),
      );
      const receipts = results.flatMap((r) => r.status === "fulfilled" && r.value ? [r.value] : []);
      if (results.some((r) => r.status === "rejected")) return reply("unavailable", 503);
      const matches = accountReceipts(receipts, attempt.account_token);
      if (!matches.length) return reply(receipts.length ? "mismatch" : "not_found");
      const items = await Promise.all(matches.map(async (entry) => ({
        reference: await fingerprint(entry.reference),
        starts_at: new Date(entry.starts).toISOString(),
        expires_at: new Date(entry.expires).toISOString(),
        revoked_at: entry.revoked === null ? null : new Date(entry.revoked).toISOString(),
        ended: entry.ended,
        replaced: await Promise.all(entry.replaced.map(fingerprint)),
      })));
      // Check assurance again after a potentially slow store call. The
      // one-time attempt also binds the DB transaction to its live session.
      await rpc("get_premium_status");
      const response = await rpc("apply_premium_restore", {
        p_attempt_id: attempt.attempt_id,
        p_account_token: matches[0].owner,
        p_store: store,
        p_items: items,
      });
      if (!["restored", "expired", "revoked", "mismatch", "denied"].includes(response?.result)) {
        return reply("unavailable", 503);
      }
      return reply(response.result);
    } catch (error) {
      // Never forward or log store exceptions: they may include a receipt or URL.
      if (error instanceof Response && [403, 503].includes(error.status)) {
        return reply(error.status === 403 ? "denied" : "unavailable", error.status);
      }
      return reply("unavailable", 503);
    }
  };
}
