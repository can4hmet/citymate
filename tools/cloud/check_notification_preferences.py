"""Exercise notification choices on loopback. Never send a notification or SMS."""

import json
import secrets
import subprocess
from concurrent.futures import ThreadPoolExecutor
from uuid import UUID

import check_blocks as local
import check_local as db
import check_second_factor as mfa
from check_local import require

TOPICS = ("appointment", "business", "reply", "pharmacy", "price")


def get(token, reject=None):
    return local.rpc("get_notification_preferences", token, reject=reject)


def save(token, topic, channel, enabled, reject=None):
    return local.rpc("set_notification_preference", token, p_topic=topic, p_channel=channel,
                     p_enabled=enabled, reject=reject)


def allowed(token, topic, channel, reject=None):
    return local.rpc("notification_delivery_allowed", token, p_topic=topic, p_channel=channel,
                     reject=reject)


def blocked(token):
    get(token, "42501")
    save(token, "reply", "push", False, "42501")
    allowed(token, "reply", "push", "42501")


def check_entitlement(uid, token):
    # Provision only this disposable account. User metadata never grants access.
    uid = UUID(uid)
    local.sql(f"""insert into citymate_private.premium_entitlements
        (user_id, starts_at, expires_at) values ('{uid}', now()-interval '1 day',
                                                now()+interval '1 day')""")
    require(get(token)["premium"] and not allowed(token, "price", "email"),
            "Premium must not opt a user in")
    save(token, "price", "email", True)
    require(allowed(token, "price", "email"), "Verified entitlement not applied")
    for update in ("revoked_at=now()", "revoked_at=null, expires_at=now()-interval '1 hour'"):
        local.sql(f"""update citymate_private.premium_entitlements set {update}
                      where user_id='{uid}'""")
        state = get(token)
        require(not state["premium"] and not state["topics"]["price"]["email"]
                and not allowed(token, "price", "email"), "Inactive entitlement honored")
        save(token, "price", "push", True, "42501")
    save(token, "price", "email", False)


def check_mobile(owner):
    # Local admin fixture with an unconfirmed mobile. Confirmation is then
    # performed via the Auth admin API, with no SMS provider or token output.
    status = json.loads(subprocess.check_output(
        ["supabase", "status", "--env", "--output-format", "json"], stderr=subprocess.DEVNULL))
    require(db.local_port(status["API_URL"]) == db.api_port, "Local stack changed")
    admin = status["SERVICE_ROLE_KEY"]
    login = db.new_login()
    path = "/auth/v1/admin/users"
    mobile = "+905" + str(100000000 + secrets.randbelow(900000000))
    user = db.request(path, {**login, "email_confirm": True, "phone": mobile,
                             "phone_confirm": False}, admin)
    path += "/" + str(UUID(user["id"]))
    try:
        token = db.request("/auth/v1/token?grant_type=password", login)["access_token"]
        local.accept((user["id"], token))
        require(not get(token)["can_sms"], "Unconfirmed destination exposed")
        save(token, "business", "sms", True, "42501")
        db.request(path, {"phone_confirm": True}, admin, method="PUT")
        state = save(token, "business", "sms", True)
        require(state["can_sms"] and state["topics"]["business"]["sms"]
                and allowed(token, "business", "sms"), "Verified destination ignored")
        require(mobile[1:] not in json.dumps(state) and login["email"] not in json.dumps(state),
                "Destination leaked")
        require(not state["topics"]["business"]["email"]
                and not allowed(owner, "business", "sms"), "Account isolation failed")
        db.check_rows(user["id"], token)
    finally:
        db.request(path, {}, admin, method="DELETE")


def check():
    local.setup()
    require(db.counts() == (0, 0, 0, 0), "Expected an empty database")
    blocked(None)
    login = db.new_login()
    uid, token = db.register({"premium": True, "can_sms": True}, login)
    try:
        blocked(token)
        local.accept((uid, token))
        defaults = {name: {"push": name != "price", "sms": False, "email": False}
                    for name in TOPICS}
        require(get(token) == {"premium": False, "can_email": True, "can_sms": False,
                               "topics": defaults,
                               "quiet_hours": {"enabled": False, "start_minute": 1320,
                                               "end_minute": 480, "time_zone": "Europe/Istanbul"}},
                "Defaults or metadata trust error")
        for topic, values in defaults.items():
            for channel, enabled in values.items():
                require(allowed(token, topic, channel) is enabled, "Decision differs from UI")
        for topic, channel in (("marketing", "push"), ("appointment", "phone"),
                               (None, "sms"), ("reply", None)):
            save(token, topic, channel, False, "22023")
            allowed(token, topic, channel, "22023")
        save(token, "reply", "push", None, "22023")
        save(token, "price", "email", True, "42501")
        save(token, "business", "sms", True, "42501")
        with ThreadPoolExecutor(max_workers=2) as pool:
            push = pool.submit(save, token, "business", "push", False)
            email = pool.submit(save, token, "business", "email", True)
            require(not push.result()["topics"]["business"]["push"]
                    and email.result()["topics"]["business"]["email"], "Wrong update response")
        choices = get(token)
        require(choices["topics"]["business"] == {"push": False, "email": True, "sms": False}
                and allowed(token, "business", "email") and not allowed(token, "business", "push"),
                "Concurrent switches overwrote each other")
        fresh = db.request("/auth/v1/token?grant_type=password", login)["access_token"]
        require(get(fresh) == choices, "Preferences lost on sign-in")
        db.request("/auth/v1/logout?scope=local", {}, fresh)
        blocked(fresh)
        check_mobile(token)
        check_entitlement(uid, token)
        factor = mfa.enroll(token, "Notifications")
        previous = token
        token = mfa.verify(token, factor)["access_token"]
        blocked(previous)
        pending = db.request("/auth/v1/token?grant_type=password", login)["access_token"]
        blocked(pending)
        require(get(token) == choices, "MFA changed preferences")
        save(token, "business", "email", False)
        require(not allowed(token, "business", "email"), "Channel disable failed")
        db.check_rows(uid, token)  # no change to marketing decisions
    finally:
        db.request("/rest/v1/rpc/delete_own_account", {}, token)
    require(db.counts() == (0, 0, 0, 0), "Account cleanup failed")
    require(db.read_row("""select (select count(*) from citymate_private.notification_preferences)
        + (select count(*) from citymate_private.premium_entitlements) n""")["n"] == 0,
            "Preference cleanup failed")
    print("Local notifications OK: defaults, verified targets, independent switches, two users, "
          "re-login, MFA, marketing separation, Premium expiry, delivery checks and cleanup.")


if __name__ == "__main__":
    check()
