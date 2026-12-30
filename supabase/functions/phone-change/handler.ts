// Only send opaque challenge IDs to the device. No client-provided step,
// verification SID, previous number or approval is authoritative.
type Config = { url: string; key: string; account: string; token: string; service: string };
type Stage = { id: string; step: "current" | "next" | "commit"; phone: string; sid?: string };
type Failure = "denied" | "limited" | "invalid" | "expired" | "unavailable";
const status = { denied: 403, limited: 429, invalid: 400, expired: 410, unavailable: 503 };
const uuid = /^[a-f\d]{8}-(?:[a-f\d]{4}-){3}[a-f\d]{12}$/i;
const mobile = /^\+905\d{9}$/;

function reply(body: object, code = 200) {
  return Response.json(body, { status: code, headers: { "Cache-Control": "no-store" } });
}
function fail(error: Failure): never {
  throw reply({ error }, status[error]);
}

export function phoneChange(config: Config, send: typeof fetch = fetch) {
  const { url, key, account, token, service } = config;

  return async (req: Request): Promise<Response> => {
    try {
      if (req.method !== "POST") return reply({ error: "invalid" }, 405);
      const bearer = req.headers.get("Authorization");
      if (!bearer?.startsWith("Bearer ")) fail("denied");
      if (!url || !key || !token || !/^AC[\da-f]{32}$/i.test(account) ||
          !/^VA[\da-f]{32}$/i.test(service)) fail("unavailable");
      const body = await req.json().catch(() => null);
      if (!body || typeof body.userId !== "string" || !uuid.test(body.userId)) fail("invalid");
      const starting = typeof body.phone === "string";
      if (starting ? !mobile.test(body.phone) || body.id != null || body.code != null
          : typeof body.id !== "string" || !uuid.test(body.id) ||
            typeof body.code !== "string" || !/^\d{6}$/.test(body.code)) fail("invalid");

      // The Auth server validates the exact bearer before we read session_id.
      // The SQL function also requires a live session belonging to this user.
      async function request(path: string, init: RequestInit) {
        const r = await send(path, {
          ...init, redirect: "error", signal: AbortSignal.timeout(5000),
        });
        if (r.status === 429) fail("limited");
        return r;
      }
      const auth = await request(url + "/auth/v1/user", {
        headers: { apikey: key, Authorization: bearer },
      });
      if (!auth.ok) fail(auth.status >= 500 ? "unavailable" : "denied");
      const user = await auth.json();
      if (user.id !== body.userId || user.is_anonymous) fail("denied");
      const payload = bearer.split(".")[1].replaceAll("-", "+").replaceAll("_", "/");
      const claims = JSON.parse(atob(payload));
      if (claims.sub !== user.id || !uuid.test(claims.session_id)) fail("denied");
      // The user response and the bearer above belong to the same request.
      // The private RPC also checks assurance on the live session.
      if (user.factors?.some((factor: { status: string }) => factor.status === "verified")
          && claims.aal !== "aal2") fail("denied");
      const headers = {
        apikey: key, Authorization: "Bearer " + key, "Content-Type": "application/json",
      };
      async function advance(action: string, args: Record<string, string>): Promise<Stage> {
        const result = await request(url + "/rest/v1/rpc/phone_change_step", {
          method: "POST", headers, body: JSON.stringify({
            p_user_id: user.id, p_session_id: claims.session_id, p_action: action, ...args,
          }),
        });
        if (!result.ok) fail("unavailable");
        const stage = await result.json();
        if (stage.error) fail(Object.hasOwn(status, stage.error) ? stage.error : "unavailable");
        if (!uuid.test(stage.id) || !["current", "next", "commit"].includes(stage.step)) {
          fail("unavailable");
        }
        return stage;
      }
      async function sms(action: "Verifications" | "VerificationCheck", fields: Record<string, string>) {
        const checking = action === "VerificationCheck";
        const result = await request(
          "https://verify.twilio.com/v2/Services/" + service + "/" + action, {
            method: "POST",
            headers: { Authorization: "Basic " + btoa(account + ":" + token) },
            body: new URLSearchParams(fields),
          },
        );
        if (checking && result.status === 404) fail("expired");
        if (!result.ok) fail("unavailable");
        return result.json();
      }

      let stage: Stage;
      if (starting) {
        stage = await advance("start", { p_phone: body.phone });
      } else {
        const check = await advance("check", { p_id: body.id });
        if (!check.sid || check.step === "commit" || !mobile.test(check.phone)) fail("expired");
        const result = await sms("VerificationCheck", {
          VerificationSid: check.sid, Code: body.code,
        });
        if (result.status !== "approved" || result.to !== check.phone ||
            result.sid !== check.sid || result.service_sid !== service) fail("invalid");
        stage = await advance("approved", { p_id: check.id, p_sid: check.sid });
        if (stage.step === "commit") {
          if (check.step !== "next" || check.phone !== stage.phone) fail("denied");
          // Only this trusted function can grant the short-lived transition.
          // The database trigger consumes it in Auth's update transaction.
          const update = await request(url + "/auth/v1/admin/users/" + user.id, {
            method: "PUT", headers, body: JSON.stringify({ phone: stage.phone, phone_confirm: true }),
          });
          if (!update.ok) fail(update.status === 422 ? "denied" : "unavailable");
          const saved = await update.json();
          if (saved.id !== user.id || !saved.phone_confirmed_at ||
              saved.phone?.replace(/^\+/, "") !== stage.phone.slice(1)) fail("unavailable");
          return reply({ step: "done" });
        }
      }
      if (stage.step === "commit" || !mobile.test(stage.phone)) fail("denied");
      const sent = await sms("Verifications", { To: stage.phone, Channel: "sms" });
      if (sent.status !== "pending" || sent.to !== stage.phone ||
          sent.service_sid !== service || !/^VE[a-f\d]{32}$/i.test(sent.sid)) fail("unavailable");
      await advance("sent", { p_id: stage.id, p_sid: sent.sid });
      return reply({ id: stage.id, step: stage.step });
    } catch (error) {
      // Never log the request, provider response, phone, token or code.
      return error instanceof Response ? error : reply({ error: "unavailable" }, 503);
    }
  };
}
