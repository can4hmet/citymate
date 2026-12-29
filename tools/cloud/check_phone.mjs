// Node 24. Real handler and loopback Auth/PostgREST. Never send actual SMS.
import { phoneChange } from "../../supabase/functions/phone-change/handler.ts";
import { randomBytes, randomInt } from "node:crypto";
import { readFileSync } from "node:fs";
import { setTimeout as delay } from "node:timers/promises";

const { url, key, publicKey, accounts: [a, b] } = JSON.parse(readFileSync(0, "utf8"));
function expect(ok, msg) { if (!ok) throw new Error(msg); }
expect(/^http:\/\/127\.0\.0\.1:\d+$/.test(url), "Expected loopback");
const number = () => "+905" + randomInt(100000000, 999999999);
const first = number(), next = number(), extra = number();
const sid = () => randomBytes(16).toString("hex");
const service = "VA" + sid();
const outbox = new Map();
const codes = new Map();
const run = phoneChange({ url, key, service, account: "AC" + sid(), token: sid() },
  async (path, opts) => {
    if (path.startsWith(url + "/")) return fetch(path, opts);
    const base = "https://verify.twilio.com/v2/Services/" + service + "/";
    const fields = opts.body;
    if (path === base + "Verifications" && fields.get("Channel") === "sms") {
      const to = fields.get("To");
      const message = { sid: "VE" + sid(), service_sid: service, to, status: "pending" };
      const code = String(randomInt(100000, 1000000));
      outbox.set(message.sid, { code, message });
      codes.set(to, code);
      return Response.json(message);
    }
    expect(path === base + "VerificationCheck", "Unexpected external request");
    const item = outbox.get(fields.get("VerificationSid"));
    if (!item) return new Response(null, {status: 404});
    if (fields.get("Code") === item.code) {
      item.message.status = "approved";
      outbox.delete(item.message.sid);
    }
    return Response.json(item.message);
  });

function headers(token) {
  return { apikey: publicKey, Authorization: "Bearer " + token, "Content-Type": "application/json" };
}
async function call(account, data, token = account.token) {
  const r = await run(new Request(url + "/functions/v1/phone-change", {
    method: "POST", headers: headers(token), body: JSON.stringify({userId: account.id, ...data}),
  }));
  const result = await r.json();
  expect(Object.keys(result).every(k => ["step", "id", "error"].includes(k)), "Unexpected response fields");
  return result;
}
async function saved(value) {
  const r = await fetch(url + "/auth/v1/user", {headers: headers(a.token)});
  const u = await r.json();
  expect(u.id === a.id && (value ? u.phone_confirmed_at && u.phone.replace(/^\+/, "") === value.slice(1)
    : !u.phone), "Unexpected registered number");
}
// Even a normal admin write outside the approved transition must fail.
async function unapproved(phone) {
  const r = await fetch(url + "/auth/v1/admin/users/" + a.id, {
    method: "PUT", redirect: "error",
    headers: { ...headers(key), apikey: key },
    body: JSON.stringify({ phone, phone_confirm: true }),
  });
  expect(!r.ok, "Unexpected phone change without a grant");
}
await unapproved(first);
await saved(null);
const direct = await fetch(url + "/rest/v1/rpc/phone_change_step", {
  method: "POST", headers: headers(a.token),
  body: JSON.stringify({p_user_id: a.id, p_session_id: a.id, p_action: "start", p_phone: first}),
});
expect(!direct.ok, "Only the server may advance challenges");
expect((await call(a, {phone:first}, b.token)).error === "denied", "Account mismatch");
expect((await call(a, {phone:"123"})).error === "invalid", "Accepted invalid mobile number");
const pair = await Promise.all([call(a, {phone:first}), call(a, {phone:first})]);
const add = pair.find(x => x.step === "next");
expect(add && pair.some(x => x.error === "limited"), "Concurrent SMS requests");
await saved(null);
expect((await call(b, {phone:first})).error === "limited", "Destination cooldown");
const proof = {id:add.id, code:codes.get(first)};
expect((await call(b, proof)).error === "expired", "Cross-user challenge");
expect((await call(a, proof, a.second)).error === "expired", "Cross-session challenge");
expect((await call(a, {...proof, code:"000000"})).error === "invalid", "Wrong code");
const done = await call(a, proof);
expect(done.step === "done", "First phone was not saved: " + done.error);
await saved(first);
expect((await call(a, proof)).error === "expired", "Used code was accepted");
console.log("First phone and account/session isolation OK. Waiting for the real SMS cooldown.");
const locked = await call(b, {phone:extra});
for (let i = 0; i < 5; i++) {
  expect((await call(b, {id:locked.id, code:"000000"})).error === "invalid", "Wrong code response");
}
expect((await call(b, {id:locked.id, code:codes.get(extra)})).error === "limited", "Attempt cap");
await delay(61000);
const change = await call(a, {phone:next});
expect(change.step === "current" && !codes.has(next), "Old number must be verified first");
expect((await call(a, {id:change.id, code:"000000"})).error === "invalid", "Wrong current code");
await saved(first);
await unapproved(next);
await saved(first);
const oldProof = {id:change.id, code:codes.get(first)};
const second = await call(a, oldProof);
expect(second.step === "next" && second.id !== change.id, "Challenge not rotated");
await saved(first);
expect((await call(a, oldProof)).error === "expired", "Reused current proof");
await unapproved(next);
await saved(first);
const final = {id: second.id, code: codes.get(next)};
expect((await call(a, {...final, phone:extra})).error === "invalid", "Changed destination");
expect((await call(a, final)).step === "done", "Second confirmation failed");
await saved(next);
expect((await call(a, final)).error === "expired", "Reused new proof");
console.log("Both SMS approvals, attempt limits, target binding and replay checks OK.");
