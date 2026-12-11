import models
import ranked
from database import SessionLocal

from test_api import answer, start


def set_rating(username, rating):
    with SessionLocal() as db:
        user = db.query(models.User).filter_by(username=username).one()
        user.rating = user.peak_rating = rating
        db.commit()


def finish(client, headers, data):
    last = None
    for q in data["questions"]:
        last = answer(client, headers, data["session_id"], q["id"]).json()
    return last


def test_rank_ladder():
    assert ranked.rank(0)["name"] == "Bronze III"
    assert ranked.rank(99)["name"] == "Bronze III"
    assert ranked.rank(100)["name"] == "Bronze II"
    assert ranked.rank(299)["name"] == "Bronze I"
    assert ranked.rank(300)["name"] == "Silver III"
    assert ranked.rank(750) == {"tier": "gold", "division": 2, "name": "Gold II", "floor": 700, "next_at": 800}
    assert ranked.rank(1499)["name"] == "Diamond I"
    assert ranked.rank(1500)["name"] == "Master" and ranked.rank(1500)["next_at"] is None


def test_rating_change_rules():
    # 5 strong answers at rating 0: (8 - 4) x 10 = +40
    assert ranked.rating_change(0, [8] * 5) == 40
    # Short sessions count less: 3 of 5 questions -> 60%
    assert ranked.rating_change(0, [8] * 3) == 24
    # Higher ranks expect more: the same session at 900 (expected 7) earns +10
    assert ranked.rating_change(900, [8] * 5) == 10
    # Losses are capped and the rating never goes below 0
    assert ranked.rating_change(1200, [0] * 5) == -35
    assert ranked.rating_change(10, [0] * 5) == -10


def test_finishing_a_session_moves_the_rating_once(client, auth_headers):
    data = start(client, auth_headers)
    first = answer(client, auth_headers, data["session_id"], data["questions"][0]["id"]).json()
    assert first["rating_change"] is None  # session not finished yet

    for q in data["questions"][1:]:
        last = answer(client, auth_headers, data["session_id"], q["id"]).json()
    change = last["rating_change"]
    assert change["before"] == 0 and change["delta"] == 24 and change["after"] == 24
    assert last["rating"] == 24 and last["rank"]["name"] == "Bronze III"

    history = client.get("/api/users/history", headers=auth_headers).json()
    assert history["history"][0]["rating_delta"] == 24


def test_skipping_everything_loses_rating(client, auth_headers):
    username = client.get("/api/users/me", headers=auth_headers).json()["username"]
    set_rating(username, 405)
    data = start(client, auth_headers)
    last = None
    for q in data["questions"]:
        last = client.post(f"/api/sessions/{data['session_id']}/questions/{q['id']}/skip", headers=auth_headers).json()
    change = last["rating_change"]
    assert change["delta"] < 0 and change["after"] == 405 + change["delta"]
    assert change["rank_before"]["name"] == "Silver II"


def test_rank_up_unlocks_rank_sprite(client, auth_headers):
    username = client.get("/api/users/me", headers=auth_headers).json()["username"]
    set_rating(username, 590)
    shop = client.get("/api/shop", headers=auth_headers).json()
    laurel = next(i for i in shop["items"] if i["id"] == "laurel")
    assert laurel == {"id": "laurel", "price": None, "owned": False, "rank": "gold"}
    assert client.post("/api/shop/laurel/equip", headers=auth_headers).status_code == 403
    assert client.post("/api/shop/laurel/buy", headers=auth_headers).status_code == 400

    last = finish(client, auth_headers, start(client, auth_headers))
    change = last["rating_change"]
    assert change["ranked_up"] and change["rank_after"]["name"] == "Gold III"
    assert change["unlocked_sprites"] == ["laurel"]
    assert "laurel" in last["owned_sprites"]
    assert client.post("/api/shop/laurel/equip", headers=auth_headers).json()["active_sprite"] == "laurel"


def test_reviews_do_not_change_rating():
    session = models.StudySession(kind=models.SESSION_KIND_REVIEW)
    user = models.User(rating=100)
    assert ranked.rate_session(user, session) is None
