from datetime import datetime, timedelta, timezone

import models
from database import SessionLocal

AUDIO = {"audio_file": ("clip.m4a", b"fake-audio", "audio/m4a")}


def start(client, headers):
    response = client.post("/api/sessions/start", files=AUDIO, headers=headers)
    assert response.status_code == 200, response.text
    return response.json()


def answer(client, headers, session_id, question_id):
    return client.post(
        f"/api/sessions/{session_id}/questions/{question_id}/answer", files=AUDIO, headers=headers
    )


def test_health(client):
    assert client.get("/api/health").json() == {"status": "active"}


def test_register_validation(client):
    bad_name = client.post("/api/auth/register", data={"username": "a b", "password": "secret123"})
    assert bad_name.status_code == 400
    short_pw = client.post("/api/auth/register", data={"username": "valid_name", "password": "123"})
    assert short_pw.status_code == 400


def test_login_rejects_wrong_password(client, auth_headers):
    response = client.post("/api/auth/login", data={"username": "tester1", "password": "wrong-password"})
    assert response.status_code == 401


def test_requires_auth(client):
    assert client.get("/api/users/history").status_code == 401
    assert client.get("/api/users/me", headers={"Authorization": "Bearer garbage"}).status_code == 401


def test_me(client, auth_headers):
    assert client.get("/api/users/me", headers=auth_headers).json()["username"].startswith("tester")


def test_start_session_stores_questions(client, auth_headers, fake_ai):
    data = start(client, auth_headers)
    assert [q["text"] for q in data["questions"]] == fake_ai.questions
    assert all(isinstance(q["id"], int) for q in data["questions"])


def test_correct_answer_is_final_and_announces_next(client, auth_headers):
    data = start(client, auth_headers)
    first, second = data["questions"][0], data["questions"][1]

    result = answer(client, auth_headers, data["session_id"], first["id"]).json()

    assert result["final"] and result["passed"]
    assert result["next_question"] == second
    assert second["text"] in result["reply"]
    assert result["audio_base64"]


def test_wrong_answer_gets_follow_up_then_second_try(client, auth_headers, fake_ai):
    data = start(client, auth_headers)
    q = data["questions"][0]
    fake_ai.grades = ["partial", "correct"]

    first_try = answer(client, auth_headers, data["session_id"], q["id"]).json()
    assert not first_try["final"]
    assert "But why?" in first_try["reply"]

    second_try = answer(client, auth_headers, data["session_id"], q["id"]).json()
    assert second_try["final"] and second_try["passed"]
    # The evaluator sees the first answer and its gap on the retry.
    assert fake_ai.evaluate_calls[1]["previous_answer"]
    assert fake_ai.evaluate_calls[1]["previous_gap"] == "Missed the key idea."

    assert answer(client, auth_headers, data["session_id"], q["id"]).status_code == 409


def test_question_from_other_user_is_hidden(client, auth_headers):
    data = start(client, auth_headers)
    client.post("/api/auth/register", data={"username": "intruder", "password": "secret123"})
    token = client.post("/api/auth/login", data={"username": "intruder", "password": "secret123"}).json()["access_token"]
    other = {"Authorization": f"Bearer {token}"}
    response = answer(client, other, data["session_id"], data["questions"][0]["id"])
    assert response.status_code == 404


def test_full_session_failure_feeds_spaced_repetition(client, auth_headers, fake_ai):
    data = start(client, auth_headers)
    q1, q2, q3 = data["questions"]
    fake_ai.grades = ["incorrect", "incorrect"]

    answer(client, auth_headers, data["session_id"], q1["id"])
    answer(client, auth_headers, data["session_id"], q1["id"])  # second miss: final fail
    skipped = client.post(f"/api/sessions/{data['session_id']}/questions/{q2['id']}/skip", headers=auth_headers).json()
    assert skipped["final"] and not skipped["passed"]
    last = answer(client, auth_headers, data["session_id"], q3["id"]).json()
    assert last["session_complete"]

    history = client.get("/api/users/history", headers=auth_headers).json()
    assert history["due_reviews"] == 2
    assert history["history"][0]["passed"] == 1 and history["history"][0]["total"] == 3

    review = client.post("/api/sessions/daily-review", headers=auth_headers).json()
    assert [q["text"] for q in review["questions"]] == [f"Review: {q1['text']}", f"Review: {q2['text']}"]

    # Asking again resumes the same unfinished review.
    again = client.post("/api/sessions/daily-review", headers=auth_headers).json()
    assert again["session_id"] == review["session_id"]

    # Passing a review moves the original up a box and schedules it later.
    answer(client, auth_headers, review["session_id"], review["questions"][0]["id"])
    with SessionLocal() as db:
        original = db.get(models.QuestionResult, q1["id"])
        assert original.srs_box == 1
        due = original.next_review_at.replace(tzinfo=timezone.utc)
        assert due > datetime.now(timezone.utc) + timedelta(days=2)


def test_caught_up_when_nothing_due(client, auth_headers):
    response = client.post("/api/sessions/daily-review", headers=auth_headers).json()
    assert response["session_id"] is None


def test_weakness_insight_is_cached(client, auth_headers, fake_ai, monkeypatch):
    for _ in range(2):
        data = start(client, auth_headers)
        for q in data["questions"]:
            client.post(f"/api/sessions/{data['session_id']}/questions/{q['id']}/skip", headers=auth_headers)

    first = client.get("/api/users/weakness-insight", headers=auth_headers).json()["insight"]
    assert first.startswith("You struggle with")

    async def boom(_):
        raise AssertionError("should use the cached insight")

    import ai
    monkeypatch.setattr(ai, "embed", boom)
    assert client.get("/api/users/weakness-insight", headers=auth_headers).json()["insight"] == first


def test_strength_is_clamped_to_verdict():
    import ai
    assert ai._clamp_strength(10, "incorrect") == 3
    assert ai._clamp_strength("x", "partial") == 5
    assert ai._clamp_strength(6.6, "correct") == 7
