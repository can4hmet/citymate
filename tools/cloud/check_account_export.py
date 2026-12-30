"""Verify the owner-only JSON export against a disposable loopback Auth stack."""

import json
from uuid import UUID

import check_blocks as pilot
import check_local as db
import check_notification_preferences as notifications
import check_second_factor as mfa
from check_local import require

PROFILE = {"display_name", "account_type", "created_at", "updated_at", "avatar_rgb",
           "email", "email_confirmed_at", "phone", "phone_confirmed_at", "providers",
           "mfa_enabled", "map_location_enabled"}
FIELDS = {
    "consents": {"consent_type", "granted", "document_version", "recorded_at", "explicit_acceptance"},
    "sessions": {"is_current", "started_at", "refreshed_at", "platform"},
    "reviews": {"review_id", "place_id", "author_label", "body", "published_at"},
    "blocks": {"kind", "created_at"},
    "reports": {"receipt", "topic", "description", "status", "created_at"},
}


def export(token, offset=0, reject=None):
    value = pilot.rpc("export_own_data", token, p_offset=offset, reject=reject)
    if reject:
        return
    expected_keys = {"owner_id", "profile", "totals", *FIELDS}
    if offset == 0:
        expected_keys.update(("premium_status", "notification_preferences"))
        settings = value.get("notification_preferences", {})
        require(set(settings) == {"premium", "can_email", "can_sms", "topics", "quiet_hours"},
                "Missing or unexpected notification fields")
        require(settings["premium"] is (value["premium_status"]["status"] == "active"),
                "Entitlements disagree within the export")
        require(set(settings["topics"]) == set(notifications.TOPICS)
                and all(set(row) == {"push", "email", "sms"} for row in settings["topics"].values())
                and set(settings["quiet_hours"]) == {"enabled", "start_minute", "end_minute", "time_zone"},
                "Unexpected channel or quiet hour fields")
        require(set(value["premium_status"]) == {
            "status", "checked_at", "starts_at", "expires_at", "revoked_at"
        }, "Unexpected premium fields")
    require(set(value) == expected_keys, "Unexpected export fields")
    require(set(value["totals"]) == set(FIELDS), "Unexpected totals")
    require(value["profile"] is None if offset else set(value["profile"]) == PROFILE,
            "Unexpected profile fields")
    for collection, fields in FIELDS.items():
        rows = value[collection]
        expected = min(20, max(0, value["totals"][collection] - offset))
        require(len(rows) == expected and all(set(row) == fields for row in rows),
                f"Unexpected {collection} page")
    return value


def check(f):
    uid, owner = f["owner"]
    other_id, other = f["other"]
    for bad in (None, -20, 1, 21):
        export(owner, bad, "22023")
    avatar = "z9+/" * (db.AVATAR_LENGTH // 4)
    db.request(f"/rest/v1/profiles?id=eq.{uid}", {"avatar_rgb": avatar}, owner, method="PATCH")
    db.request(db.SET_LOCATION, {"p_enabled": True}, owner)
    notifications.save(owner, "reply", "email", True)
    preferences = pilot.rpc("set_quiet_hours", owner, p_enabled=True, p_start_minute=1380,
                            p_end_minute=420, p_time_zone="UTC")
    require(pilot.rpc("block_review_author", owner, p_review_id=f["review_id"]), "Author block")
    places = pilot.rpc("list_city_places", owner, p_city="mersin", p_offset=0)
    for place in places:
        require(pilot.rpc("block_place", owner, p_place_id=place["place_id"]), "Place block")
    # 10,021 decisions including the initial four, all fixture entries tied
    # on timestamp. The last item must not disappear at a UI pagination cap.
    pilot.sql(f"""
        insert into public.user_consents (user_id, consent_type, granted, document_version)
        select '{UUID(uid)}'::uuid,'marketing',false,'fixture-' || i
        from generate_series(1,10017) as i
    """)
    fresh = db.request("/auth/v1/token?grant_type=password", f["login"],
                       user_agent="CityMate/Android")["access_token"]
    try:
        first = export(owner)
        require(first["owner_id"] == uid and first["totals"] == {
            "consents": 10021, "sessions": 2, "reviews": 1, "blocks": 21, "reports": 0,
        }, "Incorrect owner totals")
        require(first["notification_preferences"] == preferences, "Export lost saved channels")
        p = first["profile"]
        require(p["avatar_rgb"] == avatar and p["email"] == f["login"]["email"]
                and p["email_confirmed_at"] and not p["phone"] and not p["phone_confirmed_at"]
                and p["display_name"] == "Özel Bir" and p["account_type"] == "user"
                and p["providers"] == ["email"] and p["map_location_enabled"] is True
                and p["mfa_enabled"] is False, "Owner profile mismatch")
        require([r["review_id"] for r in first["reviews"]] == [f["own_review"]],
                "Foreign review or missing own review")
        require({r["platform"] for r in first["sessions"]} == {None, "android"}
                and [r["is_current"] for r in first["sessions"]] == [True, False],
                "Session summary mismatch")
        second = export(owner, 20)
        require(second == export(owner, 20) and first["totals"] == second["totals"],
                "Unstable page")
        require([r["kind"] for r in first["blocks"] + second["blocks"]]
                == ["user"] + ["place"] * 20, "Block count mismatch")
        require([r["document_version"] for r in first["consents"][4:] + second["consents"]]
                == [f"fixture-{n}" for n in range(1, 37)], "Unstable consent order")
        require(export(owner, 10020)["consents"][0]["document_version"] == "fixture-10017"
                and not export(owner, 10040)["consents"], "Long export truncated")
        peer = export(other)
        require(peer["notification_preferences"] == notifications.get(other) != preferences,
                "Exported another user's channels")
        require(peer["owner_id"] == other_id and not peer["blocks"]
                and not peer["profile"]["map_location_enabled"] and not peer["profile"]["avatar_rgb"]
                and peer["totals"]["consents"] == 4, "Foreign preference or profile")
        reviews = peer["reviews"] + export(other, 20)["reviews"]
        require(len({r["review_id"] for r in reviews}) == 24
                and any(r["published_at"] is None for r in reviews), "Review export incomplete")
        encoded = json.dumps(first, ensure_ascii=False)
        require(all(x not in encoded for x in (other_id, peer["profile"]["email"], "Özel İki",
                "Mavi Yolcu", f["review_id"], "Deneme Hastanesi", owner, fresh, "CityMate/Android")),
                "Export contained private fields")
    finally:
        db.request("/auth/v1/logout?scope=local", {}, fresh)
    export(fresh, reject="42501")

    factor = mfa.enroll(owner, "Export")
    elevated = mfa.verify(owner, factor)["access_token"]
    f["owner"] = (uid, elevated)
    export(owner, reject="42501")
    export(owner, 20, "42501")
    require(export(elevated)["profile"]["mfa_enabled"] is True, "Missing verified MFA")
    require(export(elevated, 20)["blocks"], "AAL2 pagination")
    pending = db.request("/auth/v1/token?grant_type=password", f["login"])["access_token"]
    export(pending, reject="42501")


if __name__ == "__main__":
    pilot.setup()
    export(None, reject="42501")
    require(db.counts() == (0, 0, 0, 0), "Expected empty test database")
    _, pending = db.register({}, db.new_login())
    try:
        export(pending, reject="42501")
    finally:
        db.request("/rest/v1/rpc/delete_own_account", {}, pending)
    with pilot.fixtures() as fixture:
        check(fixture)
    print("Local export OK: account isolation, field allowlists, long history, page boundaries, "
          "registration, MFA, logout and cleanup.")
