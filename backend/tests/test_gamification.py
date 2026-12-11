import gamification
import models
from database import SessionLocal

from test_api import answer, start


def me(client, headers):
    return client.get("/api/users/me", headers=headers).json()


def grant_points(username, points):
    with SessionLocal() as db:
        user = db.query(models.User).filter_by(username=username).one()
        user.points = points
        db.commit()


def test_first_try_points_and_streak_bonus(client, auth_headers, fake_ai):
    data = start(client, auth_headers)
    q1, q2, _ = data["questions"]

    first = answer(client, auth_headers, data["session_id"], q1["id"]).json()
    assert first["strength"] == 8 and first["first_try"]
    assert first["points_earned"] == 80 and first["streak"] == 1

    second = answer(client, auth_headers, data["session_id"], q2["id"]).json()
    assert second["points_earned"] == 96  # 80 x 1.2 streak bonus
    assert second["points"] == 176 and second["lifetime_points"] == 176


def test_follow_up_earns_half_and_breaks_streak(client, auth_headers, fake_ai):
    fake_ai.grades = ["partial", "correct"]
    data = start(client, auth_headers)
    q1 = data["questions"][0]

    retry = answer(client, auth_headers, data["session_id"], q1["id"]).json()
    assert not retry["final"] and retry["points_earned"] == 0

    final = answer(client, auth_headers, data["session_id"], q1["id"]).json()
    assert final["final"] and final["points_earned"] == 40  # 8 x 5
    assert final["streak"] == 0


def test_skip_earns_nothing_and_resets_streak(client, auth_headers):
    data = start(client, auth_headers)
    q1, q2, _ = data["questions"]
    answer(client, auth_headers, data["session_id"], q1["id"])
    skipped = client.post(
        f"/api/sessions/{data['session_id']}/questions/{q2['id']}/skip", headers=auth_headers
    ).json()
    assert skipped["points_earned"] == 0 and skipped["streak"] == 0 and skipped["points"] == 80


def test_streak_multiplier_caps_at_double():
    assert gamification.streak_multiplier(0) == 1
    assert gamification.streak_multiplier(3) == 1.6
    assert gamification.streak_multiplier(50) == 2


def test_shop_buy_and_equip(client, auth_headers):
    shop = client.get("/api/shop", headers=auth_headers).json()
    assert shop["active_sprite"] == "student"
    assert {i["id"]: i["owned"] for i in shop["items"]}["student"] is True

    poor = client.post("/api/shop/beanie/buy", headers=auth_headers)
    assert poor.status_code == 400
    assert client.post("/api/shop/beanie/equip", headers=auth_headers).status_code == 403
    assert client.post("/api/shop/nope/buy", headers=auth_headers).status_code == 404

    grant_points(me(client, auth_headers)["username"], 200)
    bought = client.post("/api/shop/beanie/buy", headers=auth_headers).json()
    assert bought["points"] == 50 and bought["active_sprite"] == "beanie"
    assert "beanie" in bought["owned_sprites"]
    assert client.post("/api/shop/beanie/buy", headers=auth_headers).status_code == 409

    back = client.post("/api/shop/student/equip", headers=auth_headers).json()
    assert back["active_sprite"] == "student"


def test_history_reports_session_points(client, auth_headers):
    data = start(client, auth_headers)
    answer(client, auth_headers, data["session_id"], data["questions"][0]["id"])
    history = client.get("/api/users/history", headers=auth_headers).json()["history"]
    assert history[0]["points"] == 80
