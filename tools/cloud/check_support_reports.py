"""Exercise reports on a disposable loopback stack, never a linked project."""

import re
from concurrent.futures import ThreadPoolExecutor
from uuid import UUID, uuid4

import check_blocks as local
import check_local as db
import check_second_factor as mfa
from check_account_export import export
from check_local import require

BODY = "Harita ekranı\n\taçılmıyor."


def submit(account, request_id, *, reject=None, **changes):
    uid, token = account
    data = dict(p_request_id=request_id, p_topic="map", p_description=BODY,
                p_expected_user_id=uid) | changes
    value = local.rpc("submit_issue_report", token, reject=reject, **data)
    if reject:
        return
    require(set(value) == {"receipt"} and re.fullmatch(r"CM-[0-9A-F]{12}", value["receipt"]),
            "Unexpected receipt or extra fields")
    return value["receipt"]


def check_guest():
    guest = (None, None)
    key = str(uuid4())
    prefix = uuid4().hex[:8] + "-0000-4000-8000-"
    try:
        for invalid in [None, "", " " * 40, "\u00a0" * 15, "\u200b" * 20,
                        "123456789 ", "a" * 2001, "a" * 10 + "\x07"]:
            submit(guest, key, p_description=invalid, reject="22023")
        for topic in ["", None, "arbitrary"]:
            submit(guest, key, p_topic=topic, reject="22023")
        submit(guest, None, reject="22023")
        submit(guest, str(UUID(int=0)), reject="22023")
        submit(guest, key, p_expected_user_id=str(uuid4()), reject="42501")
        with ThreadPoolExecutor(4) as pool:
            receipts = list(pool.map(lambda _: submit(guest, key), range(6)))
        require(len(set(receipts)) == 1, "Concurrent guest retry created duplicates")
        submit(guest, key, p_topic="other", reject="23505")
        local.sql(f"""insert into citymate_private.support_tickets
                      (request_id,topic,description)
                      select ('{prefix}' || lpad(i::text,12,'0'))::uuid,'other','Guest fixture'
                      from generate_series(1,119) i""")
        submit(guest, prefix + "000000000120", reject="PT429")
        require(submit(guest, key) == receipts[0], "Retry consumed another guest slot")
        with local.fixtures() as f:
            check_members(f, key)
        require(db.read_row("""select count(*) n from citymate_private.support_tickets""")["n"]
                == 120, "Member deletion did not cascade or guest rows changed")
    finally:
        local.sql(f"""delete from citymate_private.support_tickets
                      where request_id='{key}' or request_id::text like '{prefix}%'""")


def check_members(f, guest_key):
    owner, peer = f["owner"], f["other"]
    uid, token = owner
    key = str(uuid4())
    submit(owner, guest_key, reject="23505")
    submit(owner, key, p_expected_user_id=None, reject="42501")
    submit(owner, key, p_expected_user_id=peer[0], reject="42501")
    with ThreadPoolExecutor(4) as pool:
        receipts = list(pool.map(lambda _: submit(owner, key), range(6)))
    require(len(set(receipts)) == 1, "Concurrent member retry created duplicates")
    submit(peer, key, reject="23505")
    submit(owner, key, p_description="Başka bir açıklama", reject="23505")
    padded = "\u00a0 " + BODY.replace("\n", "\r\n") + "\u200b"
    require(submit(owner, key, p_description=padded) == receipts[0],
            "Trimmed retry failed")
    for i in range(9):
        submit(owner, str(uuid4()), p_topic=["account", "payment", "notifications"][i % 3],
               p_description="📍" * (10 if i % 2 else 2000))
    submit(owner, str(uuid4()), reject="PT429")
    require(submit(owner, key) == receipts[0], "Rate limit rejected a member retry")
    submit(peer, str(uuid4()))
    require(export(peer[1])["totals"]["reports"] == 1, "Foreign member or guest report")
    local.sql(f"""insert into citymate_private.support_tickets
                  (owner_id,request_id,topic,description,created_at)
                  select '{UUID(uid)}',gen_random_uuid(),'other','Past report',
                         now()-interval '2 hours' from generate_series(1,11)""")
    page = export(token)
    rows = page["reports"] + export(token, 20)["reports"]
    require(page["totals"]["reports"] == 21 and len({r["receipt"] for r in rows}) == 21
            and any(r["description"] == BODY and r["receipt"] == receipts[0] for r in rows),
            "Isolated report export or pagination failed")

    ended = db.request("/auth/v1/token?grant_type=password", f["login"])["access_token"]
    db.request("/auth/v1/logout?scope=local", {}, ended)
    submit((uid, ended), str(uuid4()), reject="42501")
    elevated = mfa.verify(token, mfa.enroll(token, "Report"))["access_token"]
    f["owner"] = (uid, elevated)
    submit(owner, key, reject="42501")
    require(submit(f["owner"], key) == receipts[0], "Verified member could not retry")


if __name__ == "__main__":
    local.setup()
    require(db.counts() == (0, 0, 0, 0), "Expected empty test database")
    table = db.read_row("""
        select relrowsecurity as rls,
               (select count(*) from citymate_private.support_tickets) as rows,
               has_table_privilege('anon',oid,'select,insert,update,delete') or
               has_table_privilege('authenticated',oid,'select,insert,update,delete') as direct
          from pg_class where oid='citymate_private.support_tickets'::regclass
    """)
    require(table == {"rls": True, "rows": 0, "direct": False},
            "Expected empty, RLS-protected, RPC-only support table")
    pending = db.register({}, db.new_login())
    try:
        submit(pending, str(uuid4()), reject="42501")
    finally:
        db.request("/rest/v1/rpc/delete_own_account", {}, pending[1])
    check_guest()
    print("Local reports OK: validation, concurrent retries, quotas, sessions, MFA, "
          "isolation, pagination and deletion.")
