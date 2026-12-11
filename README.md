# Docent

[![CI](https://github.com/hsh05/Docent/actions/workflows/ci.yml/badge.svg)](https://github.com/hsh05/Docent/actions/workflows/ci.yml)
[![Flutter](https://img.shields.io/badge/Flutter-Stable-02569B?logo=flutter)](https://flutter.dev/)
[![FastAPI](https://img.shields.io/badge/FastAPI-009688?logo=fastapi)](https://fastapi.tiangolo.com/)

Docent is an AI-powered study app built on the Feynman Technique: you learn a topic by teaching it.
Explain your material out loud, and an AI "student" asks you questions about it, grades your
explanations for conceptual accuracy (not keywords), and brings back what you missed on a
spaced-repetition schedule.

## How a session works

1. **Brain dump.** Record a spoken summary of what you're studying. Whisper transcribes it and
   GPT-4o writes 5-15 "why / how" questions about it, stored on the server.
2. **Teach it back.** For each question, record your explanation. The student grades it as
   *correct*, *partial* or *incorrect* and answers in its own (spoken) voice.
3. **Follow-up instead of strikes.** A weak first answer isn't the end: the student asks one
   targeted follow-up that points at the gap, and your second answer is judged together with the
   first. You can also say "I don't know" and skip.
4. **Results.** Every question shows whether you got it, and if not, what your answer was missing.
5. **Daily review.** Missed questions enter a Leitner spaced-repetition schedule
   (1, 3, 7, 16, 35 days). Each review rewords the question so you can't just recall the wording;
   pass it and the gap grows, miss it and it starts over.
6. **Weakness insight.** Embeddings of your still-weak questions are clustered with K-Means and
   the largest cluster is summarized into one diagnosis. It is cached and only recomputed when
   your set of weak questions changes.

## Architecture

### App (Flutter: Android & Windows)
* **State:** Riverpod `Notifier`s (`lib/state/game_state_notifier.dart`).
* **Audio:** `record` (AAC to a temp file) for input, `audioplayers` for the student's replies.
* **Networking:** `http` with typed errors (`ApiException`) surfaced in the UI.
* **Auth:** JWT stored in `flutter_secure_storage`, validated on launch.

### Backend (FastAPI)
* **Database:** PostgreSQL in production, SQLite locally, via SQLAlchemy.
  Schema changes are **Alembic** migrations, applied automatically on startup.
* **AI:** OpenAI (`whisper-1` transcription, `gpt-4o` question generation and grading,
  `tts-1` voice, `text-embedding-3-small` embeddings), all in `backend/ai.py`.
* **ML:** `numpy` + `scikit-learn` K-Means for weakness clustering.

| Endpoint | Purpose |
| --- | --- |
| `POST /api/auth/register`, `POST /api/auth/login` | Accounts and JWTs |
| `GET /api/users/me` | Validate the stored token |
| `POST /api/sessions/start` | Upload the brain dump, get questions |
| `POST /api/sessions/{id}/questions/{qid}/answer` | Upload an answer, get the grade, reply and voice |
| `POST /api/sessions/{id}/questions/{qid}/skip` | "I don't know" |
| `POST /api/sessions/daily-review` | Start (or resume) today's review |
| `GET /api/users/history` | Past sessions and the number of reviews due |
| `GET /api/users/weakness-insight` | Clustered weakness diagnosis |

## Local development

### Prerequisites
* Flutter SDK (stable channel)
* Python 3.11
* PostgreSQL (optional: SQLite is used when `DATABASE_URL` is not set)

### Backend
```bash
cd backend
python -m venv venv
venv\Scripts\activate            # Windows (macOS/Linux: source venv/bin/activate)
pip install -r requirements-dev.txt
```

Create `backend/.env`:
```
OPENAI_API_KEY=sk-...
SECRET_KEY=a-long-random-string     # required whenever DATABASE_URL points at Postgres
DATABASE_URL=postgresql://...        # optional; defaults to sqlite:///./docent.db
```

Run it (migrations run automatically on startup), and run the tests:
```bash
uvicorn main:app --reload
pytest
```

New schema change? Edit `models.py`, then `alembic revision --autogenerate -m "what changed"`
and review the generated file in `alembic/versions/`.

### App
```bash
flutter pub get
flutter run                                                   # uses the hosted backend
flutter run --dart-define=DOCENT_API_URL=http://10.0.2.2:8000 # Android emulator -> local backend
flutter run -d windows --dart-define=DOCENT_API_URL=http://127.0.0.1:8000
flutter analyze && flutter test
```

## CI/CD

* **CI** (`.github/workflows/ci.yml`): backend tests, `flutter analyze` and `flutter test` on
  every push to `main` and every pull request.
* **Release** (`.github/workflows/release.yml`): pushing a `v*` tag builds the Android `.apk` and
  Windows build and attaches them to a GitHub Release. Download them from the **Releases** tab.
