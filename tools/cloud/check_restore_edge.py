"""Run the actual restore handler with isolated Auth, SQL and simulated store replies."""
from datetime import datetime, timedelta, timezone
from pathlib import Path
from uuid import UUID
import json
import subprocess

import check_blocks as local
import check_local as db
from check_premium_status import check_status


def check():
    config = local.setup()
    service = json.loads(subprocess.check_output(
        ["supabase", "status", "--env", "--output-format", "json"],
        stderr=subprocess.DEVNULL))["SERVICE_ROLE_KEY"]
    with local.fixtures() as f:
        uid, owner = f["owner"]
        other = f["other"][1]
        account = local.rpc("begin_premium_restore", owner)["account_token"]

        def run(case, user=owner):
            # Do not pass any credentials through command arguments or logs.
            if user == owner:
                local.sql(f"""update citymate_private.premium_restore_accounts
                    set requested_at=now()-interval '11 seconds' where user_id='{UUID(uid)}'""")
            payload = dict(config, service=service, user=user, account=account, case=case)
            subprocess.run(["node", str(Path(__file__).with_suffix(".mjs"))],
                           input=json.dumps(payload), text=True, check=True)

        run("empty")
        check_status(owner, "free")
        run("mismatch", other)
        check_status(other, "free")
        run("failed")
        check_status(owner, "free")
        def verify_shorter_period():
            check_status(owner, "active")
            expires = local.rpc("get_premium_status", owner)["expires_at"]
            db.require(datetime.fromisoformat(expires) < datetime.now(timezone.utc)+timedelta(days=9),
                       "Obsolete purchase still supplies access")

        run("google")
        check_status(owner, "active")
        run("replacement")
        verify_shorter_period()
        run("expired")
        check_status(owner, "expired")
        run("active")
        check_status(owner, "active")
        run("active")
        check_status(owner, "active")
        run("mixed")
        verify_shorter_period()
        run("revoked")
        check_status(owner, "revoked")
        check_status(other, "free")
        db.require(db.read_row("""select count(*) n from citymate_private.premium_store_purchases
            where reference ~ '^[0-9a-f]{64}$'""")["n"] == 4, "Wrong unique reference count")
    print("Restore Edge OK: real local sessions, independent checks, retries, two accounts and refund.")


if __name__ == "__main__":
    check()
