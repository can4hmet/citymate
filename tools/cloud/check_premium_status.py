"""Verify read-only entitlement status on the isolated CityMate stack."""

from datetime import datetime, timezone
from uuid import UUID

import check_blocks as local
import check_local as db
import check_notification_preferences as notifications
import check_second_factor as mfa
from check_account_export import export
from check_local import require


def blocked(token):
    local.rpc("get_premium_status", token, reject="42501")
    export(token, reject="42501")


def check_status(token, expected):
    value = local.rpc("get_premium_status", token)
    require(set(value) == {"status", "checked_at", "starts_at", "expires_at", "revoked_at"}
            and value["status"] == expected, "Wrong status or unexpected fields")
    for field in ("checked_at", "starts_at", "expires_at", "revoked_at"):
        present = (field == "checked_at" or
                   (expected == "revoked" if field == "revoked_at" else expected != "free"))
        require((value[field] is not None) == present, "Missing or unexpected date")
        if present:
            require(datetime.fromisoformat(value[field]).tzinfo == timezone.utc, "Expected UTC")
    channels = notifications.get(token)
    require(channels["premium"] is (expected == "active"), "Notification entitlement differs")
    first = export(token)
    data = first["premium_status"]
    require(first["notification_preferences"] == channels
            and channels["premium"] is (data["status"] == "active"),
            "Export did not use the same notification entitlement")
    require(all(data[k] == value[k] for k in value if k != "checked_at"),
            "Exported entitlement differs")
    require({"premium_status", "notification_preferences"}.isdisjoint(export(token, 20)),
            "Account settings repeated on a later page")


def boundaries():
    checks = db.read_row("""
        select bool_and(citymate_private.premium_phase(
          t, t + interval '1 day', revoked, t + delta
        ) is not distinct from expected) as correct,
          not has_function_privilege('authenticated',
            'citymate_private.premium_phase(timestamptz,timestamptz,timestamptz,timestamptz)',
            'execute') as clock_private,
          not has_table_privilege('authenticated','citymate_private.premium_entitlements',
            'select,insert,update,delete') as table_private
        from (values
          (interval '-1 microsecond', null::timestamptz, 'scheduled'),
          (interval '0', null, 'active'),
          (interval '1 day -1 microsecond', null, 'active'),
          (interval '1 day', null, 'expired'),
          (interval '2 days', now(), 'revoked')
        ) samples(delta, revoked, expected)
        cross join (select statement_timestamp() as t) clock
    """)
    require(all(checks.values()), "Incorrect entitlement boundary or privileges")


def check():
    local.setup()
    require(db.counts() == (0, 0, 0, 0), "Expected an empty database")
    blocked(None)
    boundaries()
    login = db.new_login()
    uid, token = db.register({"premium": True, "status": "active"}, login)
    try:
        blocked(token)
        local.accept((uid, token))
        check_status(token, "free")
        peer = db.register({}, db.new_login())
        try:
            local.accept(peer)
            local.rpc("get_premium_status", peer[1], p_user_id=uid, reject="PGRST202")
            # Only temporary test fixtures, never a client purchase or a remote grant.
            local.sql(f"""insert into citymate_private.premium_entitlements
                (user_id,starts_at,expires_at) values ('{UUID(uid)}',
                now()+interval '1 day',now()+interval '2 days')""")
            check_status(token, "scheduled")
            local.sql(f"""update citymate_private.premium_entitlements
                set starts_at=now()-interval '1 day' where user_id='{UUID(uid)}'""")
            check_status(token, "active")
            check_status(peer[1], "free")
            notifications.save(token, "price", "push", True)
            require(notifications.allowed(token, "price", "push"), "Active entitlement ignored")
            fresh = db.request("/auth/v1/token?grant_type=password", login)["access_token"]
            check_status(fresh, "active")
            db.request("/auth/v1/logout?scope=local", {}, fresh)
            blocked(fresh)
        finally:
            db.request("/rest/v1/rpc/delete_own_account", {}, peer[1])

        factor = mfa.enroll(token, "Premium")
        previous = token
        token = mfa.verify(token, factor)["access_token"]
        blocked(previous)
        pending = db.request("/auth/v1/token?grant_type=password", login)["access_token"]
        blocked(pending)
        check_status(token, "active")
        for state, change in (("revoked", "revoked_at=now()"),
                              ("expired", "revoked_at=null,expires_at=now()-interval '1 hour'")):
            local.sql(f"""update citymate_private.premium_entitlements
                          set {change} where user_id='{UUID(uid)}'""")
            check_status(token, state)
            require(not notifications.allowed(token, "price", "push"), "Inactive alert allowed")
    finally:
        db.request("/rest/v1/rpc/delete_own_account", {}, token)
    require(db.counts() == (0, 0, 0, 0), "Account cleanup failed")
    require(db.read_row("select count(*) n from citymate_private.premium_entitlements")["n"] == 0,
            "Entitlement survived deletion")
    print("Local Premium OK: all five states, boundaries, two users, consent, MFA, re-login, "
          "sign-out, notifications, export and deletion.")


if __name__ == "__main__":
    check()
