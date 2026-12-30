// Pure provider-response contracts. No network, keys, account or store access.
import { test } from "node:test";
import assert from "node:assert/strict";
import {
  accountReceipts,
  appleReceipt,
  playReceipt,
  verifyPlayChain,
} from "../../supabase/functions/restore-purchases/receipts.ts";

const owner = "a", products = ["monthly", "annual"];
const plan = { productId: products[0], expiryTime: "2031-05-01T12:00:00Z" };
const google = {
  subscriptionState: "SUBSCRIPTION_STATE_ACTIVE",
  acknowledgementState: "ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED",
  startTime: "2031-04-01T12:00:00Z",
  externalAccountIdentifiers: { obfuscatedExternalAccountId: owner },
  lineItems: [plan],
};
const now = Date.parse("2031-04-02T12:00:00Z");
const tx = {
  type: "Auto-Renewable Subscription",
  inAppOwnershipType: "PURCHASED",
  originalTransactionId: "123456789",
  productId: products[0],
  appAccountToken: owner,
  purchaseDate: Date.parse(google.startTime),
  expiresDate: Date.parse(plan.expiryTime),
};
const play = (patch = {}, sandbox = false) =>
  playReceipt("google-token", { ...google, ...patch }, products, sandbox, now);
const apple = (patch = {}, status = 1) =>
  appleReceipt("123456789", status, { ...tx, ...patch }, products, now);

test("Google checks acknowledgement, state, product and environment", () => {
  assert.equal(play().owner, owner);
  assert.equal(play({ subscriptionState: "SUBSCRIPTION_STATE_CANCELED" }).expires, tx.expiresDate);
  for (const state of ["PENDING", "ON_HOLD", "PAUSED", "EXPIRED", "UNSPECIFIED"]) {
    assert.equal(play({ subscriptionState: "SUBSCRIPTION_STATE_" + state }), null);
  }
  assert.equal(play({ acknowledgementState: "ACKNOWLEDGEMENT_STATE_PENDING" }), null);
  assert.equal(play({ lineItems: [{ ...plan, productId: "another" }] }), null);
  assert.equal(play({ testPurchase: {} }), null);
  assert.equal(play({}, true), null);
  assert.equal(play({ testPurchase: {} }, true).owner, owner);
  assert.equal(play({ lineItems: [{ ...plan, expiryTime: "invalid" }] }), null);
});
test("Apple requires the signed original subscription and individual ownership", () => {
  assert.equal(apple().owner, owner);
  for (
    const patch of [
      { originalTransactionId: "999" },
      { productId: "other" },
      { type: "Consumable" },
      { inAppOwnershipType: "FAMILY_SHARED" },
      { purchaseDate: now + 1000 },
    ]
  ) {
    assert.equal(apple(patch), null);
  }
  assert.equal(apple({}, 3), null);
  assert.equal(apple({}, 5), null);
  assert.equal(apple({ revocationDate: now }, 1), null);
  assert.equal(apple({ revocationDate: now }, 5).revoked, now);
  assert.equal(apple({ expiresDate: now }, 2).expires, now);
});
test("unbound receipts never grant; verified refunds and expiration accompany live periods", () => {
  assert.deepEqual(
    accountReceipts([
      apple({ appAccountToken: undefined }),
      play({ externalAccountIdentifiers: {} }),
    ], owner),
    [],
  );
  assert.deepEqual(accountReceipts([apple({ appAccountToken: "b" })], owner), []);
  const expired = play({
    subscriptionState: "SUBSCRIPTION_STATE_EXPIRED",
    lineItems: [{ ...plan, expiryTime: new Date(now).toISOString() }],
  });
  assert.equal(expired.ended, true);
  const refunded = apple({ revocationDate: now }, 5);
  const paid = play();
  assert.deepEqual(accountReceipts([refunded, paid], owner), [refunded, paid]);
  const replacement = { ...paid, reference: "replacement", replaced: [paid.reference] };
  assert.deepEqual(accountReceipts([paid, replacement], owner), [replacement]);
});

test("a Play replacement cannot cross accounts or reuse a circular chain", async () => {
  const current = { ...google, linkedPurchaseToken: "old-token" };
  const verify = (previous) =>
    verifyPlayChain(
      "new-token",
      async (id) => id === "new-token" ? current : previous,
      products,
      false,
      now,
    );
  assert.equal((await verify(google)).reference, "new-token");
  assert.deepEqual((await verify(google)).replaced, ["old-token"]);
  assert.equal(
    await verify({ ...google, externalAccountIdentifiers: { obfuscatedExternalAccountId: "b" } }),
    null,
  );
  assert.equal(await verify({ ...google, testPurchase: {} }), null);
  assert.equal(await verify(current), null);
  assert.equal(await verify(null), null);
});
