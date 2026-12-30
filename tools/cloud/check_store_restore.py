"""Check restore RPCs on a disposable loopback stack. Synthetic assertions only."""

import json
import secrets
import subprocess
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timedelta, timezone
from uuid import UUID, uuid4

import check_blocks as local
import check_local as db
import check_second_factor as mfa
from check_local import require
from check_premium_status import check_status


def begin(token, uid=None):
    if uid is not None:
        # Skip the cooldown for the next case, never for the rate-limit test.
        local.sql(f"""update citymate_private.premium_restore_accounts
                      set requested_at=now()-interval '11 seconds' where user_id='{UUID(uid)}'""")
    return local.rpc("begin_premium_restore", token)


def date(days=0):
    return (datetime.now(timezone.utc) + timedelta(days=days)).isoformat()


def item(start=-5, end=25, **overrides):
    return dict(reference=secrets.token_hex(32), starts_at=date(start), expires_at=date(end),
                revoked_at=None, ended=end <= 0, replaced=[]) | overrides


def proof(attempt, *items, store="apple"):
    return dict(p_attempt_id=attempt["attempt_id"], p_account_token=attempt["account_token"],
                p_store=store, p_items=list(items) or [item()])


def apply(admin, request, result="restored", **changes):
    value = local.rpc("apply_premium_restore", admin, **{**request, **changes})
    require(value == {"result": result}, "Unexpected restore result, expected " + result)


def check_ledger(admin, uid, token, other):
    with ThreadPoolExecutor(max_workers=2) as pool:
        pair = list(pool.map(begin, (token, token)))
    require(pair.count({"error": "limited"}) == 1, "Concurrent start rate limit failed")
    a = next(x for x in pair if "attempt_id" in x)
    b = begin(other)
    require(set(a) == {"account_token", "attempt_id"} and
            len({UUID(value) for value in (*a.values(), *b.values(), uid)}) == 5,
            "Expected independent account and request identifiers")
    apple = item()
    request = proof(a, apple)
    for caller in (None, token, other):
        local.rpc("apply_premium_restore", caller, reject="42501", **request)
    apply(admin, request, "denied", p_attempt_id=str(uuid4()))
    apply(admin, request, "mismatch", p_account_token=b["account_token"])
    apply(admin, request, "denied", p_store="other")
    for bad in (None, {}, [], [item() for _ in range(6)], [apple, apple],
                [item(), item(reference="receipt")], [item(reference="AB"*32)],
                [item(starts_at="infinity")], [item(starts_at=date(26))],
                [item(expires_at=None)], [item(revoked_at=date(1))],
                [item(replaced=[apple["reference"]])], [item(ended="false")],
                [item(extra="unexpected")], [{"reference": apple["reference"]}]):
        apply(admin, request, "denied", p_items=bad)
    check_status(token, "free")
    with ThreadPoolExecutor(max_workers=2) as pool:
        list(pool.map(lambda _: apply(admin, request), range(2)))
    apply(admin, request, "denied", p_items=[item()])
    unbound = item(end=90)
    apply(admin, proof(b, unbound, apple), "mismatch")
    check_status(other, "free")
    check_status(token, "active")

    def expiry(expected):
        value = local.rpc("get_premium_status", token)
        require(datetime.fromisoformat(value["expires_at"]) ==
                datetime.fromisoformat(expected["expires_at"]), "Wrong effective period")

    def restore(*items, store="apple", result="restored"):
        attempt = begin(token, uid)
        require(attempt["account_token"] == a["account_token"] and
                attempt["attempt_id"] != a["attempt_id"], "Attempt did not rotate")
        apply(admin, proof(attempt, *items, store=store), result)

    restore(item(-35, -5), store="google", result="expired")
    apply(admin, request, "denied")
    expiry(apple)
    renewal = item(-2, 55, reference=apple["reference"])
    # The failed cross-account batch must not have reserved its first item.
    restore(renewal, unbound)
    expiry(unbound)
    restore(apple, result="denied")
    restore(renewal, unbound | {"revoked_at": date()})
    expiry(renewal)
    revoked = renewal | {"revoked_at": date()}
    restore(revoked, result="revoked")
    check_status(token, "revoked")
    restore(renewal, result="denied")
    check_status(token, "revoked")

    google = item()
    restore(google, store="google")
    restore(revoked, result="revoked")
    expiry(google)
    extension = google | {"expires_at": date(50)}
    restore(extension, store="google")
    restore(google, store="google", result="denied")
    expiry(extension)
    # Only a verified Google EXPIRED state may shorten the same period.
    early = google | {"expires_at": date(-1)}
    restore(early, store="google", result="denied")
    expiry(extension)
    restore(early | {"ended": True}, store="google", result="expired")
    require(not local.rpc("get_notification_preferences", token)["premium"],
            "Confirmed early expiry still granted access")
    restore(extension, store="google", result="denied")

    longer, short = item(end=100), item(end=12)
    restore(longer, short, store="google")
    expiry(longer)
    ancestor = secrets.token_hex(32)
    replacement = item(end=6, replaced=[longer["reference"], ancestor])
    apply(admin, proof(b, replacement, store="google"), "mismatch")
    check_status(other, "free")
    restore(replacement, short, store="google")
    expiry(short)
    restore(longer, store="google", result="denied")
    restore(item(reference=ancestor), store="google", result="denied")
    expiry(short)

    # Direct rights and store rights remain independent. Simulate a direct
    # grant first longer than the store period, then expired and then shorter.
    local.sql(f"""insert into citymate_private.premium_entitlements
        (user_id, starts_at, expires_at) values ('{UUID(uid)}',
         now()-interval '2 days', now()+interval '70 days')""")
    direct = local.rpc("get_premium_status", token)
    require(datetime.fromisoformat(direct["expires_at"]) > datetime.fromisoformat(date(69)),
            "Longer direct benefit suppressed")
    local.sql(f"""update citymate_private.premium_entitlements set expires_at=now()-interval '1 day'
                  where user_id='{UUID(uid)}'""")
    expiry(short)
    check_status(token, "active")
    local.rpc("set_notification_preference", token, p_topic="price", p_channel="push", p_enabled=True)
    require(local.rpc("notification_delivery_allowed", token, p_topic="price", p_channel="push"),
            "Store entitlement did not enable the price channel")
    local.sql(f"""update citymate_private.premium_entitlements set expires_at=now()+interval '1 day'
                  where user_id='{UUID(uid)}'""")
    expiry(short)
    restore(short | {"revoked_at": date()}, replacement | {"revoked_at": date()},
            store="google", result="revoked")
    check_status(token, "active")
    require(datetime.fromisoformat(local.rpc("get_premium_status", token)["expires_at"]) <
            datetime.fromisoformat(date(2)), "Refund did not fall back to independent benefit")
    return a["account_token"]


def check():
    local.setup()
    require(db.counts() == (0, 0, 0, 0), "Expected empty loopback Auth")
    config = json.loads(subprocess.check_output(
        ["supabase", "status", "--env", "--output-format", "json"], stderr=subprocess.DEVNULL))
    require(db.local_port(config["API_URL"]) == db.api_port, "Stack changed")
    admin = config["SERVICE_ROLE_KEY"]
    local.rpc("begin_premium_restore", reject="42501")
    local.rpc("begin_premium_restore", admin, reject="42501")
    login = db.new_login()
    uid, token = db.register({}, login)
    try:
        local.rpc("begin_premium_restore", token, reject="42501")
        local.accept((uid, token))
        peer = db.register({}, db.new_login())
        try:
            local.accept(peer)
            account = check_ledger(admin, uid, token, peer[1])
        finally:
            db.request("/rest/v1/rpc/delete_own_account", {}, peer[1])
        fresh = db.request("/auth/v1/token?grant_type=password", login)["access_token"]
        attempt = begin(fresh, uid)
        require(attempt["account_token"] == account, "New login lost account binding")
        db.request("/auth/v1/logout?scope=local", {}, fresh)
        local.rpc("begin_premium_restore", fresh, reject="42501")
        apply(admin, proof(attempt), "denied")
        attempt = begin(token, uid)
        local.sql(f"""update citymate_private.premium_restore_accounts
                       set requested_at=now()-interval '11 minutes' where user_id='{UUID(uid)}'""")
        apply(admin, proof(attempt), "denied")
        lower = db.request("/auth/v1/token?grant_type=password", login)["access_token"]
        attempt = begin(lower)
        factor = mfa.enroll(token, "Restore")
        previous = token
        token = mfa.verify(token, factor)["access_token"]
        apply(admin, proof(attempt), "denied")
        local.rpc("begin_premium_restore", previous, reject="42501")
        pending = db.request("/auth/v1/token?grant_type=password", login)["access_token"]
        local.rpc("begin_premium_restore", pending, reject="42501")
        apply(admin, proof(begin(token, uid)))
        check_status(token, "active")
    finally:
        db.request("/rest/v1/rpc/delete_own_account", {}, token)
    require(db.counts() == (0, 0, 0, 0), "Account cleanup failed")
    require(db.read_row("""select (select count(*) from citymate_private.premium_restore_accounts)
                + (select count(*) from citymate_private.premium_store_purchases)
                + (select count(*) from citymate_private.premium_entitlements) n""")["n"] == 0,
            "Store bindings survived deletion")
    print("Local store OK: caller roles, account binding, rate limit, races, period ordering, "
          "expiry, refunds, MFA, sign-out, notifications, export and cleanup.")


if __name__ == "__main__":
    check()
