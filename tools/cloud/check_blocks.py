"""Disposable loopback fixtures for the publication and account-block RPCs."""

import json
import subprocess
from contextlib import contextmanager
from pathlib import Path
from uuid import UUID, uuid4

import check_local as db
from check_local import require


def local_only():
    root = Path("/workspace/cm-local")
    require(Path.cwd().resolve() == root and not (root / "supabase/.temp/project-ref").exists()
            and not (root / "supabase/.env").exists(), "Use the isolated local stack")


def setup():
    local_only()
    config = json.loads(subprocess.check_output(
        ["supabase", "status", "--env", "--output-format", "json"], stderr=subprocess.DEVNULL))
    db.api_port = db.local_port(config["API_URL"])
    db.mail_port = db.local_port(config["MAILPIT_URL"])
    db.key = config["PUBLISHABLE_KEY"]
    return {"url": config["API_URL"], "key": db.key}


def sql(statement):
    local_only()
    result = subprocess.run(["supabase", "db", "query", statement], stdout=subprocess.PIPE)
    require(result.returncode == 0, "Local fixture operation failed")


def rpc(name, token=None, *, reject=None, **values):
    return db.request("/rest/v1/rpc/" + name, values, token, reject=reject)


def accept(account):
    uid, token = account
    require(db.request(db.ACCEPT, {"p_version": db.VERSION, "p_accepted": True,
                                  "p_expected_user_id": uid}, token) == "accepted",
            "Registration failed")


def blocked(token, f):
    for name, args in [
        ("list_own_blocks", {"p_offset": 0}),
        ("block_place", {"p_place_id": f["place_id"]}),
        ("block_review_author", {"p_review_id": f["review_id"]}),
        ("remove_own_block", {"p_block_id": f["place_id"]}),
    ]:
        rpc(name, token, reject="42501", **args)
    if token:
        rpc("list_city_places", token, p_city="mersin", p_offset=0, reject="42501")
        rpc("list_place_reviews", token, p_place_id=f["place_id"], p_offset=0, reject="42501")


@contextmanager
def fixtures(*, test_pending=False):
    """Use after setup(). Only synthetic records and dedicated test accounts."""
    local_only()
    require(db.counts() == (0, 0, 0, 0), "Expected empty local Auth")
    require(db.read_row("select count(*) n from citymate_private.places")["n"] == 0,
            "Expected empty pilot")
    stamp = uuid4().hex[:8]
    base = stamp + "-0000-4000-8000-"
    f = {"login": db.new_login(), "place_id": base + "000000000001",
         "other_place_id": base + "000000000002", "review_id": base + "000000000101",
         "hidden": base + "000000000023", "own_review": base + "000000000102",
         "hidden_review": base + "000000000123"}
    try:
        f["owner"] = db.register({"display_name": "Özel Bir"}, f["login"])
        f["other"] = db.register({"display_name": "Özel İki"}, db.new_login())
        if test_pending:
            blocked(f["owner"][1], f)
        accept(f["owner"])
        accept(f["other"])
        owner, other = (UUID(f[key][0]) for key in ("owner", "other"))
        # Keep stable page boundaries with tied timestamps. Rows 23–25 model
        # moderation, expiry, and a future publication respectively.
        sql(f"""
          insert into citymate_private.places
            (id,city,category,name,address,latitude,longitude,source_reference,
             source_updated_at,verified_at,coordinates_verified_at,publication_rights,
             published_at,valid_until)
          select ('{base}' || lpad(i::text,12,'0'))::uuid, 'mersin','hospitals',
                 'Deneme Hastanesi ' || lpad(i::text,2,'0')
                   || case when i=22 then ' Çığ Özel Eğitim ve Araştırma' else '' end,
                 'Test Mahallesi No ' || i,
                 36.807 + i * 0.0005, 34.605 + i * 0.0005, 'fixture-{stamp}',
                 now()-interval '4 days',now()-interval '3 days',now()-interval '3 days',
                 'Local synthetic data only',
                 case when i=23 then null when i=25 then now()+interval '1 day'
                      else now()-interval '2 days' end,
                 case when i=24 then now()-interval '1 day' else now()+interval '2 days' end
          from generate_series(1,25) as i
        """)
        sql(f"""
          insert into citymate_private.place_reviews
            (id,place_id,author_id,author_label,body,published_at)
          select ('{base}' || lpad((100+i)::text,12,'0'))::uuid,
                 ('{base}' || lpad((case i when 24 then 2 when 25 then 23 else 1 end)::text,12,'0'))::uuid,
                 case when i=2 then '{owner}'::uuid else '{other}'::uuid end,
                 case when i=2 then 'Yeşil Yolcu' else 'Mavi Yolcu' end,
                 'Örnek yorum ' || i, case when i=23 then null else now()-interval '1 hour' end
          from generate_series(1,25) as i
        """)
        yield f
    finally:
        for key in ("other", "owner"):
            if key in f:
                db.request("/rest/v1/rpc/delete_own_account", {}, f[key][1])
        sql(f"delete from citymate_private.places where source_reference = 'fixture-{stamp}'")
        require(db.counts() == (0, 0, 0, 0), "Account cleanup failed")
        require(db.read_row("""select (select count(*) from citymate_private.places)
            + (select count(*) from citymate_private.place_reviews)
            + (select count(*) from citymate_private.account_blocks) n""")["n"] == 0,
                "Pilot cleanup failed")


def check(f):
    import check_second_factor as mfa

    owner, other = f["owner"][1], f["other"][1]
    place, review = f["place_id"], f["review_id"]

    def places(token=None, offset=0, query=""):
        return rpc("list_city_places", token, p_city="mersin", p_offset=offset, p_query=query)

    def reviews(token=None, offset=0, target=place):
        return rpc("list_place_reviews", token, p_place_id=target, p_offset=offset)

    def blocks(token, offset=0):
        return rpc("list_own_blocks", token, p_offset=offset)

    def remove(token, row):
        return rpc("remove_own_block", token, p_block_id=row["block_id"])

    def hide_place(pid):
        return rpc("block_place", owner, p_place_id=pid)

    def hide_author(rid):
        return rpc("block_review_author", owner, p_review_id=rid)

    blocked(None, f)
    for token in (None, owner):
        rpc("list_city_places", token, p_city="mersin", p_offset=-1, reject="22023")
        rpc("list_place_reviews", token, p_place_id=place, p_offset=10001, reject="22023")
        rpc("list_city_places", token, p_city="mersin", p_offset=0, p_query="a"*101, reject="22023")
        require(not places(token, query="%") and not places(token, query="_"), "Wildcard expansion")
        require(not rpc("list_city_places", token, p_city="adana", p_offset=0), "Wrong city")
    rpc("list_own_blocks", owner, p_offset=None, reject="22023")
    first, more = places(), places(offset=20)
    require(len(first) == 20 and len(more) == 2 and first == places(owner)
            and len({r["place_id"] for r in first + more}) == 22, "Place pagination")
    require(first[0]["place_id"] == place and
            set(first[0]) == {"place_id", "name", "address", "latitude", "longitude"},
            "Unexpected place data")
    require(places(query="HASTANESİ 01") == first[:1], "Partial place search")
    for term in ("ARAŞTIRMA", "CIĞ ÖZEL", "cig ozel egitim   ve arastirma"):
        require(places(query=term) == more[-1:], "Turkish search mismatch")
    initial = reviews()
    require(len(initial) == 20 and len(reviews(offset=20)) == 2
            and len({r["review_id"] for r in initial + reviews(offset=20)}) == 22,
            "Review pagination")
    require(all(not r["can_block"] and set(r) == {"review_id", "author_label", "body", "can_block"}
                for r in initial) and not reviews(target=f["hidden"]), "Nonpublic review data")
    require(reviews(owner)[0]["can_block"] and not reviews(owner)[1]["can_block"]
            and not reviews(other)[0]["can_block"], "Incorrect ownership")
    require(not hide_author(f["own_review"]) and not hide_author(f["hidden_review"])
            and not hide_place(f["hidden"]) and not blocks(owner), "Ineligible target")
    require(hide_place(place) and not hide_place(place) and not hide_author(review),
            "Duplicate block or invisible review")
    require(not places(owner, query="01") and not reviews(owner)
            and first[0] not in places(owner), "Blocked place leaked")
    require(first == places(other) == places() and initial == reviews(), "Foreign place block")
    row, = blocks(owner)
    require(set(row) == {"block_id", "kind", "label"} and row["kind"] == "place"
            and row["label"] == first[0]["name"], "Unexpected place block metadata")
    require(not blocks(other) and not remove(other, row), "Foreign block changed")
    fresh = db.request("/auth/v1/token?grant_type=password", f["login"])["access_token"]
    try:
        require(blocks(fresh) == [row] and not reviews(fresh), "Block lost on sign-in")
        require(remove(fresh, row) and not remove(fresh, row) and places(owner) == first,
                "Unblock failed")
    finally:
        db.request("/auth/v1/logout?scope=local", {}, fresh)
    blocked(fresh, f)

    require(hide_author(review) and not hide_author(review), "Duplicate author block")
    row, = blocks(owner)
    require(row["kind"] == "user" and row["label"] == "Mavi Yolcu"
            and set(row) == {"block_id", "kind", "label"}, "Private author data")
    require([r["review_id"] for r in reviews(owner)] == [f["own_review"]]
            and not reviews(owner, target=f["other_place_id"]), "Blocked author visible")
    require(len(reviews(other)) == 20 and reviews() == initial, "Foreign author block")
    require(remove(owner, row) and reviews(owner)[0]["review_id"] == review, "Author restore")
    for published in first + more:
        require(hide_place(published["place_id"]), "Place block failed")
    page = blocks(owner) + blocks(owner, 20)
    require(len(blocks(owner)) == 20 and len({r["block_id"] for r in page}) == 22
            and not places(owner) and not blocks(other), "Block pagination")
    for row in page:
        require(remove(owner, row), "Remove paged block")
    require(hide_author(review), "Missing author block")
    # Withdrawing a review cannot leave the previous author label exposed.
    sql(f"update citymate_private.place_reviews set published_at=null where id='{UUID(review)}'")
    require(blocks(owner)[0]["label"] == "Kullanıcı" and len(reviews(owner)) == 1,
            "Withdrawn author label exposed")
    factor = mfa.enroll(owner, "CityMate")
    previous = owner
    owner = mfa.verify(owner, factor)["access_token"]
    f["owner"] = (f["owner"][0], owner)
    blocked(previous, f)
    require(hide_place(place) and len(blocks(owner)) == 2 and not reviews(owner),
            "AAL2 access failed")
    db.request("/rest/v1/rpc/delete_own_account", {}, other)
    del f["other"]
    require([r["kind"] for r in blocks(owner)] == ["place"] and len(reviews()) == 1,
            "Deleted account still referenced")
    db.request("/rest/v1/rpc/delete_own_account", {}, owner)
    del f["owner"]
    require(not reviews() and db.read_row(
        "select count(*) n from citymate_private.account_blocks")["n"] == 0, "Owner cascade")


if __name__ == "__main__":
    setup()
    with fixtures(test_pending=True) as pilot:
        check(pilot)
    print("Local blocks OK: publication rules, search, guests, two accounts, pagination, "
          "AAL2, re-login, revoked sessions, unblock, withdrawal, cascades and cleanup.")
