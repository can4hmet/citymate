"""Verify the phone-change function with disposable loopback Auth and fake SMS."""
import json
from pathlib import Path
import subprocess
import check_local as db


def check():
    db.require(Path.cwd() == Path("/workspace/cm-local"), "Use the local stack")
    status = json.loads(subprocess.check_output(
        ["supabase", "status", "--env", "--output-format", "json"],
        stderr=subprocess.DEVNULL))
    db.api_port = db.local_port(status["API_URL"])
    db.mail_port = db.local_port(status["MAILPIT_URL"])
    db.key = status["PUBLISHABLE_KEY"]
    db.require(db.counts() == (0, 0, 0, 0), "Expected an empty test database")
    accounts = []
    try:
        for name in ("Deniz", "Bahar"):
            login = db.new_login()
            uid, token = db.register({"display_name": name}, login)
            accounts.append({"id": uid, "token": token})
            db.require(db.request(db.ACCEPT, {
                "p_version": db.VERSION, "p_accepted": True, "p_expected_user_id": uid
            }, token) == "accepted", "Missing consent")
            accounts[-1]["second"] = db.request(
                "/auth/v1/token?grant_type=password", login)["access_token"]
        # Private subprocess pipe, never command line arguments or printed.
        subprocess.run(["node", str(Path(__file__).with_suffix(".mjs"))], check=True,
                       input=json.dumps(dict(url=status["API_URL"],
                                             key=status["SERVICE_ROLE_KEY"],
                                             publicKey=db.key, accounts=accounts)), text=True)
    finally:
        for account in accounts:
            db.request("/rest/v1/rpc/delete_own_account", {}, account["token"])
    db.require(db.counts() == (0, 0, 0, 0), "Account cleanup failed")
    remaining = db.read_row("""select (select count(*) from citymate_private.phone_changes) +
                             (select count(*) from citymate_private.phone_sms_limits) as n""")
    db.require(int(remaining["n"]) == 0, "Stale phone data after account deletion")
    print("Phone change OK, test accounts and phone data removed.")


if __name__ == "__main__":
    check()
