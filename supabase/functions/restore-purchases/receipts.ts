// Only the server's store adapters may supply these values. Never parse a
// client-provided subscription state, account binding, time or product.
export type Receipt = {
  reference: string;
  owner: string | undefined;
  starts: number;
  expires: number;
  revoked: number | null;
  ended: boolean;
  replaced: string[];
};

type PlaySubscription = {
  linkedPurchaseToken?: string;
  acknowledgementState?: string;
  subscriptionState?: string;
  startTime?: string;
  externalAccountIdentifiers?: { obfuscatedExternalAccountId?: string };
  lineItems?: { productId?: string; expiryTime?: string }[];
  testPurchase?: object;
};

export function playReceipt(
  token: string,
  purchase: PlaySubscription,
  products: string[],
  sandbox: boolean,
  now: number,
): Receipt | null {
  if (
    purchase.acknowledgementState !== "ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED" ||
    (purchase.testPurchase != null) !== sandbox || !Array.isArray(purchase.lineItems)
  ) return null;
  const starts = Date.parse(purchase.startTime ?? "");
  const expires = Math.max(
    ...purchase.lineItems
      .filter((item) => products.includes(item.productId ?? ""))
      .map((item) => Date.parse(item.expiryTime ?? "")),
  );
  if (!(starts <= now && expires > starts)) return null;
  // Canceling automatic renewal preserves access through the paid period.
  const state = purchase.subscriptionState;
  if (state === "SUBSCRIPTION_STATE_EXPIRED") {
    if (expires > now) return null;
  } else if (
    state !== "SUBSCRIPTION_STATE_ACTIVE" &&
    state !== "SUBSCRIPTION_STATE_CANCELED" &&
    state !== "SUBSCRIPTION_STATE_IN_GRACE_PERIOD"
  ) return null;
  return {
    reference: token,
    owner: purchase.externalAccountIdentifiers?.obfuscatedExternalAccountId,
    starts,
    expires,
    revoked: null,
    ended: state === "SUBSCRIPTION_STATE_EXPIRED",
    replaced: [],
  };
}

// Upgrades and resubscriptions may replace Play tokens. A new plan must
// neither inherit an unbound purchase nor change its CityMate owner.
export async function verifyPlayChain(
  token: string,
  read: (id: string) => Promise<PlaySubscription | null>,
  products: string[],
  sandbox: boolean,
  now: number,
): Promise<Receipt | null> {
  const purchase = await read(token);
  if (!purchase) return null;
  const receipt = playReceipt(token, purchase, products, sandbox, now);
  if (!receipt?.owner) return null;
  let linked = purchase.linkedPurchaseToken;
  const seen = new Set([token]);
  while (linked) {
    if (seen.has(linked) || seen.size >= 5 || /^\.+$/.test(linked)) return null;
    seen.add(linked);
    receipt.replaced.push(linked);
    const prior = await read(linked);
    if (
      !prior || (prior.testPurchase != null) !== sandbox ||
      prior.externalAccountIdentifiers?.obfuscatedExternalAccountId !== receipt.owner
    ) return null;
    linked = prior.linkedPurchaseToken;
  }
  return receipt;
}

type SignedTransaction = {
  originalTransactionId?: string;
  appAccountToken?: string;
  type?: string;
  productId?: string;
  inAppOwnershipType?: string;
  purchaseDate?: number;
  expiresDate?: number;
  revocationDate?: number;
};

export function appleReceipt(
  id: string,
  status: number | undefined,
  tx: SignedTransaction,
  products: string[],
  now: number,
): Receipt | null {
  const { purchaseDate: starts, expiresDate: expires, revocationDate: revoked } = tx;
  if (
    tx.originalTransactionId !== id || tx.type !== "Auto-Renewable Subscription" ||
    tx.inAppOwnershipType !== "PURCHASED" || !products.includes(tx.productId ?? "") ||
    typeof starts !== "number" || typeof expires !== "number" ||
    !(starts <= now && expires > starts)
  ) return null;
  // Apple status 1 is active, 2 expired and 5 revoked. Billing retry and
  // unverified grace periods cannot extend the signed paid interval.
  if (status === 5) {
    if (typeof revoked !== "number" || !(revoked <= now)) return null;
  } else if (revoked != null || (status !== 1 && !(status === 2 && expires <= now))) return null;
  return {
    reference: id,
    owner: tx.appAccountToken?.toLowerCase(),
    starts,
    expires,
    revoked: revoked ?? null,
    ended: status === 2,
    replaced: [],
  };
}

// Preserve every verified closure, not just the longest live period. A
// replacement can appear in the same store reply as its old subscription.
export function accountReceipts(receipts: Receipt[], owner: string): Receipt[] {
  const matching = receipts.filter((r) => r.owner === owner);
  const replaced = new Set(matching.flatMap((r) => r.replaced));
  return matching.filter((r) => !replaced.has(r.reference));
}
