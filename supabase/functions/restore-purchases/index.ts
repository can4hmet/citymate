import { restorePurchases } from "./handler.ts";
import { configuredStore } from "./stores.ts";

Deno.serve(restorePurchases({
  url: Deno.env.get("SUPABASE_URL") ?? "",
  publicKey: Deno.env.get("SUPABASE_ANON_KEY") ?? "",
  serviceKey: Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "",
  store: (name) => configuredStore(name, (key) => Deno.env.get(key)),
}));
