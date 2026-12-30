"""Quiet hours on disposable loopback Auth and REST. No message delivery."""

import check_blocks as local
import check_local as db
import check_notification_preferences as notifications
import check_second_factor as mfa
from check_local import require


def schedule(enabled=False, start=1320, end=480, zone="Europe/Istanbul"):
    return {"enabled": enabled, "start_minute": start, "end_minute": end, "time_zone": zone}


def update(token, values, reject=None):
    return local.rpc("set_quiet_hours", token, reject=reject,
                     **{"p_" + k: v for k, v in values.items()})


def blocked(token):
    notifications.blocked(token)
    update(token, schedule(True), "42501")


def boundaries():
    # Test exact instants privately. The public RPC accepts no test clock.
    rows = db.read_row("""
        select bool_and(citymate_private.in_quiet_hours(a,b,zone,instant::timestamptz)
                        is not distinct from expected) as correct,
          not has_function_privilege('authenticated',
           'citymate_private.in_quiet_hours(integer,integer,text,timestamptz)', 'execute')
           as private_clock
        from (values
          (540,600,'UTC','2026-05-01 08:59:59Z',false),
          (540,600,'UTC','2026-05-01 09:00Z',true),
          (540,600,'UTC','2026-05-01 09:59:59Z',true),
          (540,600,'UTC','2026-05-01 10:00Z',false),
          (1320,480,'Europe/Istanbul','2026-05-01 18:59:59Z',false),
          (1320,480,'Europe/Istanbul','2026-05-01 19:00Z',true),
          (1320,480,'Europe/Istanbul','2026-05-01 21:00Z',true),
          (1320,480,'Europe/Istanbul','2026-05-02 04:59:59Z',true),
          (1320,480,'Europe/Istanbul','2026-05-02 05:00Z',false),
          (1439,0,'UTC','2026-05-01 23:59:59Z',true),
          (1439,0,'UTC','2026-05-02 00:00Z',false),
          -- New York skips 02:00 in March and repeats 01:30 in November.
          (90,180,'America/New_York','2026-03-08 06:59:59Z',true),
          (90,180,'America/New_York','2026-03-08 07:00Z',false),
          (90,100,'America/New_York','2026-11-01 05:30Z',true),
          (90,100,'America/New_York','2026-11-01 06:30Z',true),
          (90,100,'America/New_York','2026-11-01 06:40Z',false)
        ) samples(a,b,zone,instant,expected)
    """)
    require(rows["correct"] and rows["private_clock"], "Clock validation failed")


def check_preferences(token, peer):
    defaults = notifications.get(token)
    require(defaults["quiet_hours"] == schedule(), "Wrong defaults")
    for invalid in (schedule(None), schedule(True, None), schedule(end=None),
                    schedule(start=-1), schedule(start=1440), schedule(end=-1),
                    schedule(end=1440), schedule(start=480)):
        update(token, invalid, "22023")
    for zone in (None, "", "PST", "+03", "UTC+03", "Europe/Unknown", "Turkey/IST", "a"*129):
        update(token, schedule(True, zone=zone), "22023")
    require(notifications.get(token) == defaults, "Invalid input changed choices")
    local.rpc("notification_delivery_allowed", token, p_topic="reply", p_channel="push",
              p_at="2026-05-02T00:00:00Z", reject="PGRST202")
    update(token, schedule(True, 1439, 0, "UTC"))

    # Pick a narrow live interval 14 hours ahead of UTC, not server local time.
    minute = db.read_row("""select floor(extract(epoch from
        (statement_timestamp() at time zone 'Pacific/Kiritimati')::time)/60)::int as m""")["m"]
    start, end = (minute - 10) % 1440, (minute + 10) % 1440
    quiet = schedule(True, start, end, "Pacific/Kiritimati")
    initial = update(token, quiet)
    require(initial == {**defaults, "quiet_hours": quiet}, "Setting changed channels")
    latest = notifications.save(token, "appointment", "email", True)
    require(latest == notifications.get(token) and latest["quiet_hours"] == quiet,
            "Channel update lost quiet hours")
    require(latest["topics"]["appointment"]["email"] and latest["topics"]["reply"]["push"],
            "Quiet hours replaced a channel setting")
    require(not notifications.allowed(token, "reply", "push")
            and not notifications.allowed(token, "appointment", "email"),
            "Delivery allowed during quiet hours")
    require(notifications.get(peer) == defaults and notifications.allowed(peer, "reply", "push"),
            "Schedule crossed accounts")
    notifications.allowed(token, "unknown", "push", "22023")
    update(token, schedule(True, end, start, "Pacific/Kiritimati"))
    require(notifications.allowed(token, "reply", "push")
            and notifications.allowed(token, "appointment", "email")
            and not notifications.allowed(token, "appointment", "sms")
            and not notifications.allowed(token, "price", "push"),
            "Decision outside quiet hours ignored eligibility")
    disabled = {**quiet, "enabled": False}
    require(update(token, disabled) == {**latest, "quiet_hours": disabled}
            and notifications.allowed(token, "appointment", "email"),
            "Disabling schedule lost values or muted delivery")
    return update(token, quiet)


def check():
    local.setup()
    require(db.counts() == (0, 0, 0, 0), "Expected an empty database")
    boundaries()
    blocked(None)
    login = db.new_login()
    uid, token = db.register({}, login)
    try:
        blocked(token)
        local.accept((uid, token))
        peer = db.register({}, db.new_login())
        try:
            local.accept(peer)
            saved = check_preferences(token, peer[1])
        finally:
            db.request("/rest/v1/rpc/delete_own_account", {}, peer[1])
        new = db.request("/auth/v1/token?grant_type=password", login)["access_token"]
        require(notifications.get(new) == saved, "Schedule lost on sign-in")
        db.request("/auth/v1/logout?scope=local", {}, new)
        blocked(new)
        factor = mfa.enroll(token, "Quiet hours")
        previous = token
        token = mfa.verify(token, factor)["access_token"]
        blocked(previous)
        pending = db.request("/auth/v1/token?grant_type=password", login)["access_token"]
        blocked(pending)
        require(notifications.get(token) == saved, "AAL2 changed preferences")
        require(update(token, schedule()) == {**saved, "quiet_hours": schedule()},
                "AAL2 write failed")
        db.check_rows(uid, token)
    finally:
        db.request("/rest/v1/rpc/delete_own_account", {}, token)
    require(db.counts() == (0, 0, 0, 0), "Account cleanup failed")
    require(db.read_row("select count(*) n from citymate_private.quiet_hours")["n"] == 0,
            "Quiet hours survived account deletion")
    print("Local quiet hours OK: two accounts, live decisions, DST, interval boundaries, "
          "channel preservation, re-login, MFA, invalid inputs and deletion.")


if __name__ == "__main__":
    check()
