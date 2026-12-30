"""Exercise CityMate through loopback Auth, Mailpit and REST. No remote mode."""

import json
import re
import secrets
import subprocess
import time
from concurrent.futures import ThreadPoolExecutor
from contextlib import ExitStack
from html import unescape
from http.client import HTTPConnection
from pathlib import Path
from urllib.parse import parse_qs, urlsplit

LEGAL = Path(__file__).resolve().parents[2] / "app/lib/features/legal/data/legal_documents.dart"
VERSION = re.search(r"String currentVersion = '([^']+)'", LEGAL.read_text()).group(1)
STATUS = "/rest/v1/rpc/registration_consent_status"
ACCEPT = "/rest/v1/rpc/accept_registration_consents"
GET_LOCATION = "/rest/v1/rpc/get_map_location_enabled"
SET_LOCATION = "/rest/v1/rpc/set_map_location_enabled"
AVATAR_LENGTH = 168 * 168 * 4  # Base64 characters for 3 RGB bytes per pixel.


def require(ok, message):
    if not ok:
        raise RuntimeError(message)


def request(path, data=None, token=None, *, mail=False, method=None, reject=None, auth_error=None,
            user_agent=None):
    # HTTPConnection never follows redirects. Do not open links from email.
    headers = {"Content-Type": "application/json"}
    if user_agent:
        headers["User-Agent"] = user_agent
    if not mail:
        headers["apikey"] = key
    if token:
        headers["Authorization"] = f"Bearer {token}"
    if method == "PATCH":
        headers["Prefer"] = "return=representation"
    conn = HTTPConnection("127.0.0.1", mail_port if mail else api_port, timeout=10)
    try:
        body = json.dumps(data) if data is not None else None
        conn.request(method or ("POST" if body else "GET"), path, body, headers)
        response = conn.getresponse()
        if auth_error:
            error = json.loads(response.read()) if 400 <= response.status < 500 else {}
            require(error.get("error_code") == auth_error,
                    f"Expected Auth error {auth_error}, got HTTP {response.status}")
            return None
        if reject:
            error = json.loads(response.read()) if 400 <= response.status < 500 else {}
            require(error.get("code") == reject,
                    f"Expected SQLSTATE {reject} from {path.split('?')[0]}, got HTTP {response.status}")
            if reject == "23514":
                require(not error.get("details"), "Invalid profile exposed row details")
            return None
        require(200 <= response.status < 300,
                f"{path.split('?')[0]} returned HTTP {response.status}")
        content = response.read()
        return json.loads(content) if content else None
    finally:
        conn.close()


def confirmation(email, kind="signup"):
    for _ in range(30):
        for msg in request("/api/v1/messages", mail=True)["messages"]:
            if any(to["Address"] == email for to in msg["To"]):
                html = request("/api/v1/message/" + msg["ID"], mail=True)["HTML"]
                if kind == "email_change":
                    if "CityMate · E-posta değişikliği" not in html:
                        continue
                    codes = re.findall(r">([0-9]{6})<", html)
                    require(len(codes) == 1 and "href=" not in html,
                            "Expected a single change code, without a link")
                    return codes[0]
                # The old inbox also contains a signup link. Match type and token
                # on the same link and never follow a URL from the email.
                for link in re.findall(r'href="([^"]+)"', html):
                    query = parse_qs(urlsplit(unescape(link)).query)
                    if query.get("type") == [kind]:
                        tokens = query.get("token", [])
                        require(len(tokens) == 1, "Missing or ambiguous confirmation token")
                        return tokens[0]
        time.sleep(0.3)
    raise RuntimeError("Local confirmation mail timed out")


def new_login():
    return {"email": f"citymate-{secrets.token_hex(8)}@example.com",
            "password": secrets.token_urlsafe(24)}


def register(metadata, login):
    user = request("/auth/v1/signup", {**login, "data": metadata})
    require("access_token" not in user, "Email confirmation is disabled")
    verified = request("/auth/v1/verify", {
        "type": "signup", "token_hash": confirmation(login["email"])
    })
    require(verified["user"]["id"] == user["id"], "Confirmation mismatch")
    request("/auth/v1/logout", {}, verified["access_token"])
    session = request("/auth/v1/token?grant_type=password", login)
    require(session["user"]["id"] == user["id"], "Session mismatch")
    return user["id"], session["access_token"]


def check_rows(uid, token):
    rows = request("/rest/v1/profiles?select=id", token=token)
    require(rows == [{"id": uid}], "Profile visibility mismatch")
    rows = request("/rest/v1/user_consents?select=user_id,consent_type,granted,"
                   "document_version,recorded_at,explicit_acceptance", token=token)
    require(all(row["user_id"] == uid and row["document_version"] == VERSION
                and row["recorded_at"] for row in rows), "Consent visibility mismatch")
    mandatory = [row for row in rows if row["consent_type"] != "marketing"]
    require(len(mandatory) == 3 and all(row["explicit_acceptance"] and row["granted"]
            for row in mandatory) and {row["consent_type"] for row in mandatory} ==
            {"terms", "privacy", "kvkk_notice"}, "Missing or duplicated explicit consent")
    require(len({row["recorded_at"] for row in mandatory}) == 1,
            "Mandatory documents recorded at different times")
    require(all(not row["granted"] and not row["explicit_acceptance"]
                for row in rows if row["consent_type"] == "marketing"), "Unexpected opt-in")


def check_registration(owner, other):
    uid, token = owner
    version = {"p_version": VERSION}
    args = {**version, "p_accepted": True, "p_expected_user_id": uid}
    denied = "42501"
    for session in (None, token):  # guest and unregistered member
        request(GET_LOCATION, {}, session, reject=denied)
        request(SET_LOCATION, {"p_enabled": True}, session, reject=denied)
    request(STATUS, version, reject=denied)
    request(ACCEPT, args, reject=denied)
    for _, session in (owner, other):
        require(request(STATUS, version, session) == "required", "Automatic approval")
    for invalid in (None, "", "unknown", VERSION + "-old"):
        require(request(STATUS, {"p_version": invalid}, token) == "outdated",
                "Client version mismatch not reported")
        require(request(ACCEPT, {**args, "p_version": invalid}, token) == "outdated",
                "Invalid version accepted")
    for invalid in ({"p_accepted": False}, {"p_accepted": None},
                    {"p_expected_user_id": other[0]}, {"p_expected_user_id": None}):
        request(ACCEPT, {**args, **invalid}, token, reject=denied)
    require(counts() == (2, 2, 2, 2), "Unexpected decisions before acceptance")

    table = "/rest/v1/user_consents"
    choice = {"user_id": uid, "consent_type": "marketing", "granted": True,
              "document_version": VERSION}
    request(table, choice, token, reject=denied)
    request(table, {**choice, "granted": False}, token)
    profile = f"/rest/v1/profiles?id=eq.{uid}"
    update = {"display_name": "Updated"}
    request(profile, update, token, method="PATCH", reject=denied)
    request(profile, {"avatar_rgb": "A" * AVATAR_LENGTH}, token, method="PATCH", reject=denied)

    with ThreadPoolExecutor(max_workers=4) as pool:
        results = list(pool.map(lambda _: request(ACCEPT, args, token), range(4)))
    require(results == ["accepted"] * 4 and request(STATUS, version, token) == "accepted",
            "Concurrent acceptance failed")
    require(request(STATUS, {"p_version": VERSION + "-old"}, token) == "outdated",
            "Old version accepted on a completed account")
    check_rows(*owner)
    require(request(STATUS, version, other[1]) == "required", "Foreign status changed")
    require(request(ACCEPT, {**args, "p_expected_user_id": other[0]}, other[1]) == "accepted",
            "Second acceptance failed")
    check_rows(*other)


def check_map_preferences(owner, other):
    token = owner[1]
    require(request(GET_LOCATION, {}, token) is False, "Location must default to off")
    request(SET_LOCATION, {"p_enabled": None}, token, reject="22023")
    for enabled in (True, False, True):
        require(request(SET_LOCATION, {"p_enabled": enabled}, token) is enabled
                and request(GET_LOCATION, {}, token) is enabled, "Location preference mismatch")
    require(request(GET_LOCATION, {}, other[1]) is False, "Foreign location preference visible")
    require(request(SET_LOCATION, {"p_enabled": False}, other[1]) is False
            and request(GET_LOCATION, {}, token) is True, "Foreign preference affected owner")


def check_device_sessions(owner, other, login):
    """Only this account's sessions are listed. Auth keeps this session on sign-out."""
    path = "/rest/v1/rpc/list_own_sessions"
    token = owner[1]
    request(path, {}, reject="42501")
    request(path, {"p_offset": -1}, token, reject="22023")
    first = request(path, {}, token)
    require(len(first) == 1 and first[0]["is_current"], "Missing current session")
    require(set(first[0]) == {"is_current", "started_at", "refreshed_at", "platform"}
            and first[0]["platform"] is None, "Unexpected session metadata")
    second = request("/auth/v1/token?grant_type=password", login,
                     user_agent="CityMate/Android")
    require(request(GET_LOCATION, {}, second["access_token"]) is True,
            "Location preference lost after sign-in")
    rows = request(path, {}, token)
    require(len(rows) == 2 and rows[0]["is_current"] and not rows[1]["is_current"]
            and rows[1]["platform"] == "android", "Incorrect device list")
    require(request(path, {"p_offset": 1}, token) == rows[1:], "Session page mismatch")
    require(request(path, {}, second["access_token"])[0]["platform"] == "android",
            "Current device must be relative to the requesting session")
    require(len(request(path, {}, other[1])) == 1, "Another account's sessions were mixed in")
    request("/auth/v1/logout?scope=others", {}, token)
    request(GET_LOCATION, {}, second["access_token"], reject="42501")
    request(SET_LOCATION, {"p_enabled": False}, second["access_token"], reject="42501")
    require(request(path, {}, token) == first, "Sign-out did not keep the current session")
    require(len(request(path, {}, other[1])) == 1, "Sign-out affected another account")
    request("/auth/v1/token?grant_type=refresh_token",
            {"refresh_token": second["refresh_token"]}, auth_error="refresh_token_not_found")


def check_avatars(owner, other):
    uid, token = owner
    path = f"/rest/v1/profiles?id=eq.{uid}&select=display_name,avatar_rgb"
    second = f"/rest/v1/profiles?id=eq.{other[0]}&select=avatar_rgb"
    first = {"avatar_rgb": "A" * AVATAR_LENGTH}
    replacement = {"avatar_rgb": "z9+/" * (AVATAR_LENGTH // 4)}
    clear = {"avatar_rgb": None}
    request(path, reject="42501")
    request(path, first, method="PATCH", reject="42501")
    before = request(path, token=token)[0]
    require(before["avatar_rgb"] is None, "Unexpected initial avatar")
    require(request(path, first, token, method="PATCH") == [{**before, **first}],
            "Avatar upload changed the name")
    require(request(second, replacement, other[1], method="PATCH") == [replacement],
            "Second avatar upload failed")
    for target, stranger in ((path, other[1]), (second, token)):
        require(request(target, token=stranger) == [], "Foreign avatar visible")
        for change in (first, clear):
            require(request(target, change, stranger, method="PATCH") == [],
                    "Foreign avatar edited")
    require(request(second, token=other[1]) == [replacement], "Second avatar changed")
    require(request(path, {"display_name": "Deniz"}, token, method="PATCH") ==
            [{"display_name": "Deniz", **first}], "Name edit changed the avatar")

    # Name and avatar edits are a single atomic PATCH. Reject even a valid
    # name if the avatar is malformed and leave both stored values intact.
    for suffix in ("A", "AAA", "A=", "A-", "A_", "A ", "A\n", "ş"):
        invalid = {"display_name": "Ada", "avatar_rgb": "A" * (AVATAR_LENGTH - 2) + suffix}
        request(path, invalid, token, method="PATCH", reject="23514")
    require(request(path, token=token) == [{"display_name": "Deniz", **first}],
            "Invalid avatar caused a partial update")
    updated = {"display_name": "Ada", **replacement}
    require(request(path, updated, token, method="PATCH") == [updated],
            "Joint name and avatar update failed")
    return path, updated


def check_profiles(owner, other, login):
    uid, token = owner
    own = f"/rest/v1/profiles?id=eq.{uid}&select=display_name"
    foreign = f"/rest/v1/profiles?id=eq.{other[0]}&select=display_name"
    update = {"display_name": "Ada"}
    request(own, reject="42501")
    request(own, update, method="PATCH", reject="42501")
    for protected in ({"id": other[0]}, {"account_type": "business"},
                      {"created_at": "2001-01-01T00:00:00Z"},
                      {"updated_at": "2001-01-01T00:00:00Z"}):
        request(own, {**update, **protected}, token, method="PATCH", reject="42501")

    # Both accounts have accepted. A filtered PATCH can succeed with zero rows.
    require(request(foreign, token=token) == [], "Foreign profile visible")
    require(request(foreign, update, token, method="PATCH") == [], "Foreign profile updated")
    require(request(foreign, token=other[1]) == [{"display_name": "Kullanıcı"}],
            "Invalid signup fallback or foreign profile changed")

    for name in ("李明", "🌳" * 60, "İpek O’Neil 👩‍💻"):
        saved = request(own, {"display_name": f"\ufeff\t {name}\u00a0\u3000"}, token,
                        method="PATCH")
        require(saved == [{"display_name": name}] and request(own, token=token) == saved,
                "Profile name normalization or readback failed")
    for invalid in (None, "", "  ", " 🌳 ", "a" * 61, "\t\t", "\u00a0\u00a0",
                    "\u200b\u200d", "\u2800\ufe0f", "\u2060 \U000e0100",
                    "Ad\na", "Ad\ta", "Ad\u0085a", "Ad\u2028a", "Ad\u202ea"):
        request(own, {"display_name": invalid}, token, method="PATCH", reject="23514")
    require(request(own, token=token) == saved, "Rejected name persisted")

    # A fresh session still has the signup metadata. Its profile must carry
    # both edits, independently of the original client and its token.
    path, updated = check_avatars(owner, other)
    session = request("/auth/v1/token?grant_type=password", login)
    fresh = session["access_token"]
    try:
        require(session["user"]["id"] == uid, "Profile session mismatch")
        require(request(path, token=fresh) == [updated], "Profile lost after sign-in")
        # Keep the second photo in place to exercise deletion by cascade.
        removed = {**updated, "avatar_rgb": None}
        require(request(path, {"avatar_rgb": None}, fresh, method="PATCH") == [removed]
                and request(path, token=token) == [removed], "Avatar removal failed")
    finally:
        request("/auth/v1/logout?scope=local", {}, fresh)


def check_password_change():
    login = new_login()
    uid, token = register({}, login)
    try:
        updated = new_login()["password"] + "a8"
        change = {"password": updated}
        request("/auth/v1/user", change, token, method="PUT",
                auth_error="current_password_required")
        request("/auth/v1/user", {**change, "current_password": new_login()["password"]},
                token, method="PUT", auth_error="current_password_invalid")
        user = request("/auth/v1/user", {**change, "current_password": login["password"]},
                       token, method="PUT")
        require(user["id"] == uid, "Password change user mismatch")
        endpoint = "/auth/v1/token?grant_type=password"
        request(endpoint, login, auth_error="invalid_credentials")
        fresh = request(endpoint, {**login, "password": updated})
        require(fresh["user"]["id"] == uid, "New password sign-in failed")
        token = fresh["access_token"]
        # A verified recovery session must still be able to reset without
        # an old password. Never follow the emailed link.
        time.sleep(1.1)
        request("/auth/v1/recover", {"email": login["email"]})
        recovery = request("/auth/v1/verify", {
            "type": "recovery", "token_hash": confirmation(login["email"], "recovery")
        })
        require(recovery["user"]["id"] == uid, "Recovery changed user")
        token = recovery["access_token"]
        reset = request("/auth/v1/user", {"password": new_login()["password"] + "a8"},
                        token, method="PUT")
        require(reset["id"] == uid, "Password recovery failed")
    finally:
        request("/rest/v1/rpc/delete_own_account", {}, token)


def check_email_change(account, login, *, new_first):
    uid, original = account
    old, new = login["email"], new_login()["email"]
    profile = "/rest/v1/profiles?select=id,display_name,avatar_rgb"
    consents = "/rest/v1/user_consents?order=id.asc"
    before = request(profile, token=original), request(consents, token=original)
    require(len(before[0]) == 1 and before[0][0]["id"] == uid, "Profile owner mismatch")

    def check_session(token, address):
        user = request("/auth/v1/user", token=token)
        require(user["id"] == uid and user["email"] == address, "Email session mismatch")

    pending = request("/auth/v1/user", {"email": new}, original, method="PUT")
    require(pending.get("new_email") == new, "Email change not pending")
    check_session(original, old)
    recipients = (new, old) if new_first else (old, new)
    first, second = (confirmation(address, "email_change") for address in recipients)
    require(first != second, "Email change reused a confirmation token")
    def verify(address, code, *, reject=False):
        return request("/auth/v1/verify", {
            "type": "email_change", "email": address, "token": code,
        }, auth_error="otp_expired" if reject else None)

    verify(recipients[0], second, reject=True)
    check_session(original, old)
    for address, code, active, inactive in (
        (recipients[0], first, old, new), (recipients[1], second, new, old)
    ):
        # Log out only the extra sessions, even if a later assertion fails.
        with ExitStack() as sessions:
            result = verify(address, code)
            if code == first:
                verify(address, code, reject=True)
            confirmed = result.get("access_token")
            if confirmed:
                sessions.callback(request, "/auth/v1/logout?scope=local", {}, confirmed)
                check_session(confirmed, new)
            require(bool(confirmed) == (code == second), "Unexpected email confirmation session")
            check_session(original, active)
            password = "/auth/v1/token?grant_type=password"
            fresh = request(password, {**login, "email": active})["access_token"]
            sessions.callback(request, "/auth/v1/logout?scope=local", {}, fresh)
            check_session(fresh, active)
            request(password, {**login, "email": inactive}, auth_error="invalid_credentials")
            require((request(profile, token=fresh), request(consents, token=fresh)) == before,
                    "Email change altered the profile or consent history")
    require(counts() == (2, 2, 2, 9), "Unexpected totals after email change")


def check_marketing(owner, other):
    uid, token = owner
    table = "/rest/v1/user_consents"
    decision = {"user_id": uid, "consent_type": "marketing", "granted": True,
                "document_version": VERSION}

    # Exercise the public API as an ordinary user, never a service role.
    denied = "42501"  # insufficient_privilege, including row-level security
    request(table, decision, reject=denied)
    request(table, {**decision, "user_id": other[0]}, token, reject=denied)
    for extra in ({"recorded_at": "2099-01-01T00:00:00Z"},
                  {"recorded_at": "2001-01-01T00:00:00Z"},
                  {"document_version": "   "}, {"document_version": VERSION + "-old"},
                  {"explicit_acceptance": True}):
        request(table, {**decision, **extra}, token, reject=denied)
    # GENERATED ALWAYS rejects explicit IDs even before the privilege check.
    request(table, {**decision, "id": 999999}, token, reject="428C9")
    for kind in ("terms", "privacy", "kvkk_notice", "analytics", "location_personalisation"):
        request(table, {**decision, "consent_type": kind}, token, reject=denied)

    own = f"{table}?user_id=eq.{uid}&consent_type=eq.marketing"
    request(own, {"granted": True}, token, method="PATCH", reject=denied)
    request(own, token=token, method="DELETE", reject=denied)
    require(request(own + "&select=id", token=other[1]) == [], "Foreign consent visible")

    for choice in (True, False):
        request(table, {**decision, "granted": choice}, token)
        latest = request(own + "&select=granted&order=id.desc&limit=1", token=token)
        require(latest == [{"granted": choice}], "Latest consent mismatch")

    history = request(own + "&select=granted,recorded_at&order=id.asc", token=token)
    require([row["granted"] for row in history] == [False, False, True, False] and
            all(row["recorded_at"] for row in history), "Consent history mismatch")
    check_rows(*other)


def read_row(sql):
    result = subprocess.check_output([
        "supabase", "db", "query", "--read-only", "--output-format", "json", sql
    ])
    return json.loads(result)["rows"][0]


def counts():
    row = read_row("""select (select count(*) from auth.users) as users,
                    (select count(*) from auth.sessions) as sessions,
                    (select count(*) from public.profiles) as profiles,
                    (select count(*) from public.user_consents) as consents""")
    return tuple(int(row[k]) for k in ("users", "sessions", "profiles", "consents"))


def local_port(url):
    match = re.fullmatch(r"http://127[.]0[.]0[.]1:([0-9]+)", url)
    require(match, "Expected a loopback endpoint")
    return int(match[1])


if __name__ == "__main__":
    require(Path.cwd() == Path("/workspace/cm-local"), "Use start-local.sh")
    status = json.loads(subprocess.check_output([
        "supabase", "status", "--env", "--output-format", "json"
    ], stderr=subprocess.DEVNULL))
    api_port = local_port(status["API_URL"])
    mail_port = local_port(status["MAILPIT_URL"])
    key = status["PUBLISHABLE_KEY"]
    require(counts() == (0, 0, 0, 0), "Expected an empty test database")
    check_password_change()
    # Identity inserts must work without letting a client reset the sequence.
    grants = read_row("""select bool_or(has_sequence_privilege(
        role_name, pg_get_serial_sequence('public.user_consents', 'id'),
        'SELECT, UPDATE, USAGE')) as direct_access
        from (values ('anon'), ('authenticated')) as clients(role_name)""")
    require(grants["direct_access"] is False, "Consent sequence is accessible to clients")
    accounts = []
    try:
        login, other_login = new_login(), new_login()
        accounts.append(register({}, login))
        accounts.append(register({
            "display_name": "\u200b\u200d", "consent_marketing": True,
            "consent_document_version": VERSION, "explicit_acceptance": True,
        }, other_login))
        require(counts() == (2, 2, 2, 2), "Signup fabricated consent")
        check_registration(*accounts)
        require(counts() == (2, 2, 2, 9), "Unexpected totals after registration")
        check_map_preferences(*accounts)
        check_device_sessions(*accounts, login)
        check_profiles(*accounts, login)
        check_email_change(accounts[0], login, new_first=False)
        check_email_change(accounts[1], other_login, new_first=True)
        check_marketing(*accounts)
        require(counts() == (2, 2, 2, 11), "Unexpected totals after marketing decisions")
    finally:
        for _, token in accounts:
            request("/rest/v1/rpc/delete_own_account", {}, token)
    require(counts() == (0, 0, 0, 0), "Unexpected totals after account deletion")
    require(read_row("select count(*) as total from citymate_private.map_preferences")["total"] == 0,
            "Map preferences survived deletion")
    print("Local OK: current-password validation, recovery, 2 profile registrations, Mailpit confirmations, login, explicit consent, "
          "concurrent submissions, map preferences, device sessions and remote sign-out, profile name and photo edits, re-login, permissions, "
          "two email OTPs in both orders, wrong inbox and replay rejected, history, row isolation, "
          "deletion (0/0/0/0).")
