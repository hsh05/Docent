import os
import sys
import tempfile
from pathlib import Path

import pytest

BACKEND_DIR = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(BACKEND_DIR))

# Must be set before the app modules are imported.
_db_dir = tempfile.mkdtemp(prefix="docent-test-")
os.environ["DATABASE_URL"] = f"sqlite:///{Path(_db_dir, 'test.db').as_posix()}"
os.environ["SECRET_KEY"] = "test-secret-key-that-is-at-least-32-bytes"
os.environ.setdefault("OPENAI_API_KEY", "sk-test-not-used")

from fastapi.testclient import TestClient  # noqa: E402

import ai  # noqa: E402
import main  # noqa: E402
from database import engine  # noqa: E402


class FakeAI:
    """Stands in for OpenAI. Tests set `grades` to script the evaluator's verdicts."""

    def __init__(self):
        self.transcript = "Photosynthesis turns light, water and carbon dioxide into glucose and oxygen."
        self.questions = ["Why do plants need light?", "Where does the oxygen come from?", "What is glucose for?"]
        self.grades: list[str] = []
        self.evaluate_calls: list[dict] = []

    async def transcribe(self, audio, filename):
        return self.transcript

    async def generate_questions(self, topic):
        return list(self.questions)

    async def evaluate_answer(self, **kwargs):
        self.evaluate_calls.append(kwargs)
        verdict = self.grades.pop(0) if self.grades else "correct"
        return {
            "verdict": verdict,
            "strength": {"correct": 8, "partial": 5, "incorrect": 1}[verdict],
            "feedback": "" if verdict == "correct" else "Missed the key idea.",
            "reply": "Oh, I get it!" if verdict == "correct" else "Hmm, I'm confused.",
            "follow_up": "" if verdict == "correct" or kwargs["is_last_attempt"] else "But why?",
        }

    async def speak(self, text):
        return b"mp3"

    async def rephrase_for_review(self, questions):
        return [f"Review: {q}" for q in questions]

    async def embed(self, texts):
        return [[float(i % 2), float(i)] for i, _ in enumerate(texts)]

    async def diagnose_weakness(self, questions):
        return f"You struggle with {len(questions)} related ideas."


@pytest.fixture
def fake_ai(monkeypatch):
    fake = FakeAI()
    for name in (
        "transcribe", "generate_questions", "evaluate_answer", "speak",
        "rephrase_for_review", "embed", "diagnose_weakness",
    ):
        monkeypatch.setattr(ai, name, getattr(fake, name))
    return fake


@pytest.fixture
def client(fake_ai):
    with TestClient(main.app) as test_client:  # runs startup migrations
        yield test_client
    # Fresh data for every test.
    from database import Base
    with engine.begin() as conn:
        for table in reversed(Base.metadata.sorted_tables):
            conn.execute(table.delete())


_user_counter = 0


@pytest.fixture
def auth_headers(client):
    global _user_counter
    _user_counter += 1
    username = f"tester{_user_counter}"
    assert client.post("/api/auth/register", data={"username": username, "password": "secret123"}).status_code == 201
    token = client.post("/api/auth/login", data={"username": username, "password": "secret123"}).json()["access_token"]
    return {"Authorization": f"Bearer {token}"}
