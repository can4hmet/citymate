"""Exercise CityMate through loopback Auth, Mailpit and REST. No remote mode."""

import json
import re
import secrets
import subprocess
import time
from http.client import HTTPConnection
from pathlib import Path


def require(ok, message):
    if not ok:
        raise RuntimeError(message)


def request(path, data=None, token=None, *, mail=False, method=None, reject=None):
    # HTTPConnection never follows redirects. Do not open links from email.
    headers = {"Content-Type": "application/json"}
    if not mail:
        headers["apikey"] = key
    if token:
        headers["Authorization"] = f"Bearer {token}"
    conn = HTTPConnection("127.0.0.1", mail_port if mail else api_port, timeout=10)
    try:
        body = json.dumps(data) if data is not None else None
        conn.request(method or ("POST" if body else "GET"), path, body, headers)
        response = conn.getresponse()
        if reject:
            require(400 <= response.status < 500 and
                    json.loads(response.read()).get("code") == reject,
                    f"Expected SQLSTATE {reject} from {path.split('?')[0]}, got HTTP {response.status}")
            return None
        require(200 <= response.status < 300,
                f"{path.split('?')[0]} returned HTTP {response.status}")
        content = response.read()
        return json.loads(content) if content else None
    finally:
        conn.close()


def confirmation(email):
    for _ in range(30):
        for msg in request("/api/v1/messages", mail=True)["messages"]:
            if any(to["Address"] == email for to in msg["To"]):
                html = request("/api/v1/message/" + msg["ID"], mail=True)["HTML"]
                match = re.search(r"[?&]token=([A-Za-z0-9_-]+)", html)
                require(match, "Missing confirmation token")
                return match[1]
        time.sleep(0.3)
    raise RuntimeError("Local confirmation mail timed out")


def register():
    email = f"citymate-{secrets.token_hex(8)}@example.com"
    login = {"email": email, "password": secrets.token_urlsafe(24)}
    metadata = {"display_name": "CityMate Test", "consent_document_version": "local"}
    user = request("/auth/v1/signup", {**login, "data": metadata})
    require("access_token" not in user, "Email confirmation is disabled")
    verified = request("/auth/v1/verify", {
        "type": "signup", "token_hash": confirmation(email)
    })
    require(verified["user"]["id"] == user["id"], "Confirmation mismatch")
    request("/auth/v1/logout", {}, verified["access_token"])
    session = request("/auth/v1/token?grant_type=password", login)
    require(session["user"]["id"] == user["id"], "Session mismatch")
    return user["id"], session["access_token"]


def check_rows(uid, token):
    rows = request("/rest/v1/profiles?select=id", token=token)
    require(rows == [{"id": uid}], "Profile visibility mismatch")
    rows = request("/rest/v1/user_consents?select=user_id,consent_type,granted,document_version",
                   token=token)
    require(len(rows) == 4 and all(row["user_id"] == uid and
            row["document_version"] == "local" for row in rows), "Consent visibility mismatch")
    require({row["consent_type"]: row["granted"] for row in rows} ==
            {"terms": True, "privacy": True, "kvkk_notice": True, "marketing": False},
            "Consent decisions mismatch")


def check_marketing(owner, other):
    uid, token = owner
    table = "/rest/v1/user_consents"
    decision = {"user_id": uid, "consent_type": "marketing", "granted": True,
                "document_version": "local"}

    # Exercise the public API as an ordinary user, never a service role.
    denied = "42501"  # insufficient_privilege, including row-level security
    request(table, decision, reject=denied)
    request(table, {**decision, "user_id": other[0]}, token, reject=denied)
    for extra in ({"recorded_at": "2099-01-01T00:00:00Z"},
                  {"recorded_at": "2001-01-01T00:00:00Z"},
                  {"document_version": "   "}):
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
    require([row["granted"] for row in history] == [False, True, False] and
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
    # Identity inserts must work without letting a client reset the sequence.
    grants = read_row("""select bool_or(has_sequence_privilege(
        role_name, pg_get_serial_sequence('public.user_consents', 'id'),
        'SELECT, UPDATE, USAGE')) as direct_access
        from (values ('anon'), ('authenticated')) as clients(role_name)""")
    require(grants["direct_access"] is False, "Consent sequence is accessible to clients")
    accounts = []
    try:
        for _ in range(2):
            accounts.append(register())
        require(counts() == (2, 2, 2, 8), "Unexpected signup totals")
        for account in accounts:
            check_rows(*account)
        check_marketing(*accounts)
        require(counts() == (2, 2, 2, 10), "Unexpected totals after marketing decisions")
    finally:
        for _, token in accounts:
            request("/rest/v1/rpc/delete_own_account", {}, token)
    require(counts() == (0, 0, 0, 0), "Unexpected totals after account deletion")
    print("Local OK: 2 registrations, Mailpit confirmations, login, consent history, permissions, row isolation, deletion (0/0/0/0).")
