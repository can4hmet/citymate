import { phoneChange } from "./handler.ts";

Deno.serve(phoneChange({
  url: Deno.env.get("SUPABASE_URL") ?? "",
  key: Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "",
  account: Deno.env.get("TWILIO_ACCOUNT_SID") ?? "",
  token: Deno.env.get("TWILIO_AUTH_TOKEN") ?? "",
  service: Deno.env.get("CITYMATE_PHONE_VERIFY_SID") ?? "",
}));
