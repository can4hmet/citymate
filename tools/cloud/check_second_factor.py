"""Exercise TOTP only on CityMate's disposable loopback Supabase stack."""

import json
import subprocess
import time
from pathlib import Path

import pyotp

import check_local as db


def enroll(token, name):
    data = db.request("/auth/v1/factors",
                      {"factor_type": "totp", "issuer": "CityMate", "friendly_name": name}, token)
    return data["id"], pyotp.TOTP(data["totp"]["secret"])


def verify(token, factor, *, wrong=False):
    fid, authenticator = factor
    prefix = f"/auth/v1/factors/{fid}"
    challenge = db.request(prefix + "/challenge", {}, token)["id"]
    code = authenticator.now()
    if wrong:
        code = "invalid"
    return db.request(prefix + "/verify", {"challenge_id": challenge, "code": code}, token,
                      auth_error="mfa_verification_failed" if wrong else None)


def allowed(token):
    db.require(db.request(db.GET_LOCATION, {}, token) is True, "Location preference unavailable")
    db.require(len(db.request("/rest/v1/profiles?select=id", token=token)) == 1, "Profile hidden")
    db.require(db.request(db.STATUS, {"p_version": db.VERSION}, token) == "accepted",
               "Consent unavailable after verification")
    rows = db.request("/rest/v1/rpc/list_own_sessions", {}, token)
    db.require(rows and rows[0]["is_current"], "Session unavailable after verification")


def blocked(token):
    db.request(db.GET_LOCATION, {}, token, reject="42501")
    db.request(db.SET_LOCATION, {"p_enabled": False}, token, reject="42501")
    for table in ("profiles", "user_consents"):
        db.require(db.request("/rest/v1/" + table + "?select=id", token=token) == [],
                   "Data visible before second factor")
    db.request(db.STATUS, {"p_version": db.VERSION}, token, reject="42501")
    db.request("/rest/v1/rpc/list_own_sessions", {}, token, reject="42501")


def check():
    login = db.new_login()
    uid, token = db.register({"display_name": "Deniz"}, login)
    try:
        db.request(db.ACCEPT, {"p_version": db.VERSION, "p_accepted": True,
                             "p_expected_user_id": uid}, token)
        db.require(db.request(db.SET_LOCATION, {"p_enabled": True}, token) is True,
                   "Could not enable location")
        allowed(token)
        primary = enroll(token, "CityMate")
        allowed(token)
        previous = token
        token = verify(token, primary)["access_token"]
        blocked(previous)
        allowed(token)
        db.require(db.request(db.SET_LOCATION, {"p_enabled": True}, token) is True,
                   "AAL2 location preference update failed")
        backup = enroll(token, "CityMate Backup")
        token = verify(token, backup)["access_token"]
        allowed(token)
        fresh = db.request("/auth/v1/token?grant_type=password", login)
        pending = fresh["access_token"]
        db.require(len(fresh["user"]["factors"]) == 2, "Missing recovery factor")
        blocked(pending)
        db.request("/rest/v1/rpc/delete_own_account", {}, pending, reject="42501")
        db.request(db.ACCEPT, {"p_version": db.VERSION, "p_accepted": True,
                             "p_expected_user_id": uid}, pending, reject="42501")
        verify(pending, primary, wrong=True)
        blocked(pending)
        # Use the next validity period, never replay an enrollment code.
        time.sleep(31 - time.time() % 30)
        token = verify(pending, backup)["access_token"]
        allowed(token)
        blocked(pending)
        db.request("/auth/v1/factors/" + primary[0], token=token, method="DELETE")
        db.request("/auth/v1/factors/" + backup[0], token=token, method="DELETE")
        allowed(token)
        previous = token
        db.request("/auth/v1/logout?scope=local", {}, previous)
        token = db.request("/auth/v1/token?grant_type=password", login)["access_token"]
        blocked(previous)
        allowed(token)
    finally:
        db.request("/rest/v1/rpc/delete_own_account", {}, token)


if __name__ == "__main__":
    db.require(Path.cwd() == Path("/workspace/cm-local"), "Only local Supabase is supported")
    config = json.loads(subprocess.check_output(
        ["supabase", "status", "--env", "--output-format", "json"],
        stderr=subprocess.DEVNULL,
    ))
    db.api_port = db.local_port(config["API_URL"])
    db.mail_port = db.local_port(config["MAILPIT_URL"])
    db.key = config["PUBLISHABLE_KEY"]
    db.require(db.counts() == (0, 0, 0, 0), "Expected an empty test database")
    check()
    db.require(db.counts() == (0, 0, 0, 0), "Expected clean database")
    print("Local MFA OK: pairing, recovery device, AAL2 permissions and session lifetime.")
