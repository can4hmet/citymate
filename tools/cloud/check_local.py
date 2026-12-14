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


def request(path, data=None, token=None, *, mail=False):
    # HTTPConnection never follows redirects. Do not open links from email.
    headers = {"Content-Type": "application/json"}
    if not mail:
        headers["apikey"] = key
    if token:
        headers["Authorization"] = f"Bearer {token}"
    conn = HTTPConnection("127.0.0.1", mail_port if mail else api_port, timeout=10)
    try:
        body = json.dumps(data) if data is not None else None
        conn.request("POST" if body else "GET", path, body, headers)
        response = conn.getresponse()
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


def counts():
    sql = """select (select count(*) from auth.users) as users,
                    (select count(*) from auth.sessions) as sessions,
                    (select count(*) from public.profiles) as profiles,
                    (select count(*) from public.user_consents) as consents"""
    result = subprocess.check_output([
        "supabase", "db", "query", "--read-only", "--output-format", "json", sql
    ])
    row = json.loads(result)["rows"][0]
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
    accounts = []
    try:
        for _ in range(2):
            accounts.append(register())
        require(counts() == (2, 2, 2, 8), "Unexpected signup totals")
        for account in accounts:
            check_rows(*account)
    finally:
        for _, token in accounts:
            request("/rest/v1/rpc/delete_own_account", {}, token)
    require(counts() == (0, 0, 0, 0), "Unexpected totals after account deletion")
    print("Local OK: 2 registrations, Mailpit confirmations, login, row isolation, deletion (0/0/0/0).")
