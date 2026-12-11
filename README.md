# Docent

[![CI](https://github.com/hsh05/Docent/actions/workflows/ci.yml/badge.svg)](https://github.com/hsh05/Docent/actions/workflows/ci.yml)
[![Latest release](https://img.shields.io/github/v/release/hsh05/Docent)](https://github.com/hsh05/Docent/releases/latest)
![Platforms](https://img.shields.io/badge/platforms-Android%20%7C%20Windows-7C4DFF)

**Learn it by teaching it.** Docent is a study app where *you* are the teacher. You explain a topic
out loud, and an AI student who knows nothing about it asks you questions. If your explanation
doesn't hold up, the student notices, asks you to clarify, and brings the question back on a later
day until you really understand it.

It's built on the [Feynman Technique](https://en.wikipedia.org/wiki/Learning_by_teaching): if you
can't explain something simply, you don't understand it yet. Rereading notes feels productive;
explaining them shows you exactly where the gaps are.

<p align="center">
  <img src="docs/screenshots/brain-dump.png" width="24%" alt="Recording a spoken summary of the topic">
  <img src="docs/screenshots/follow-up.png" width="24%" alt="The AI student asking a follow-up question">
  <img src="docs/screenshots/results.png" width="24%" alt="Session results with feedback per question">
  <img src="docs/screenshots/progress.png" width="24%" alt="Progress, daily review and the AI insight">
</p>
<p align="center">
  <img src="docs/screenshots/student.png" width="24%" alt="Your student: points, streak and the sprite shop">
  <img src="docs/screenshots/rank-up.png" width="24%" alt="Rank-up celebration after reaching Gold">
  <img src="docs/screenshots/settings.png" width="24%" alt="Settings with five colour themes">
</p>

## How it works

### 1. Explain what you're studying
Tap the mic and talk through the topic in your own words, as if you were giving a short lesson.
Docent transcribes it and writes 5 to 15 questions about it. They are "why" and "how" questions,
not trivia, so you can't answer them by repeating a definition.

### 2. Answer the student's questions out loud
The student reads each question aloud and you answer by speaking. Your answer is graded on whether
the *idea* is right, not whether you used the right keywords. The student replies in its own voice
and moves on to the next question.

### 3. Get a second chance, with a hint
A weak first answer isn't the end. The student asks **one follow-up question** aimed at exactly
what your answer was missing, like a real student would ("Stronger how, though?"). Your second
answer is judged together with the first. If you have no idea, tap **I don't know - skip**.

### 4. See what you missed, and why
The results screen lists every question: which ones you got first try, which ones you got after the
follow-up, and for the ones you missed, what your explanation was lacking.

### 5. Review on the right day
Missed questions go into your **daily review**, scheduled with spaced repetition: they come back
after 1 day, then 3, 7, 16 and 35 days as long as you keep getting them right. Miss one and it
starts over. Each review rewords the question, so you have to understand it rather than remember
the wording.

### 6. Find your weak spot
The **AI Diagnostic Insight** looks across all the questions you're still struggling with, groups
similar ones together, and tells you the pattern in plain language, for example that you name the
right concept but stop before explaining *why* it happens.

### 7. Earn points and dress up your student
The student is a little pixel character that reacts to you: it listens while you talk, thinks
while your answer is graded, cheers when you nail it, scratches its head at a weak answer, sweats
at a wrong one, catches fire on a streak, and nods off while the server wakes up.

Every answer earns points based on how strong it was:

| Answer | Points |
| --- | --- |
| Right on the first try | strength (0-10) × 10 |
| Right after the follow-up | strength × 5 |
| Skipped | 0 |
| Streak bonus | +20% for each first-try answer already in a row, up to ×2 |
| Passing a daily-review question | ×1.5 |

Spend points in the **Student** tab on outfits (beanie, headphones, graduation cap, lab coat,
wizard hat, crown) and characters (robot, cat, ghost).

### 8. Climb the ranks
Next to the student is a rank badge: Bronze, Silver, Gold, Platinum and Diamond, each with
divisions III, II and I, and Master at the top. Your rank comes from a **rating** that moves after
every finished study session (daily reviews don't count):

* Each question scores its strength, 70% of it if you needed the follow-up, half if you got it
  wrong, and nothing if you skipped.
* The higher your rank, the better the session has to be to gain rating. An average below what
  your rank expects loses rating.
* One session moves you by at most +40 or -35, and short sessions count for less.

Each division is 100 rating; Master starts at 1500. Ranking up gets its own celebration, and
reaching Gold, Diamond and Master unlocks outfits you can't buy: Champion, Knight and Dragon.
The **Student** tab shows your rank and how far you are from the next one. Ranks are personal;
there's no public leaderboard.

### 9. Make it yours
Pick one of five dark themes (Purple, Ocean, Forest, Sunset, Rose) in **Settings**; the default
student's hoodie changes colour to match. Sound effects can be turned off there too.

## Download

Get the latest version from the [Releases page](https://github.com/hsh05/Docent/releases/latest):

* **Android:** download `Docent.apk` and open it on your phone (you may need to allow
  installing apps from your browser or file manager).
* **Windows:** download `Docent-Windows.zip`, extract it, and run `docent.exe`.

Create an account in the app and start your first session. The server sleeps when no one is using
it, so the first launch of the day can take up to a minute while it wakes up.

<p align="center">
  <img src="docs/screenshots/sign-in.png" width="24%" alt="Sign-in screen">
</p>

---

## For developers

### Architecture

**App (Flutter, Android & Windows)**
* **State:** Riverpod `Notifier`s (`lib/state/game_state_notifier.dart`).
* **Audio:** `record` (AAC to a temp file) for input, `audioplayers` for the student's replies.
* **Networking:** `http` with typed errors (`ApiException`) surfaced in the UI.
* **Auth:** JWT stored in `flutter_secure_storage`, validated on launch.
* **Student sprite:** 24×24 pixel art kept as data in `lib/sprites/` (poses in
  `student_art.dart`, outfits and characters in `sprite_catalog.dart`), drawn by a small
  `CustomPainter` engine in `pixel_sprite.dart`.
* **Themes:** `lib/theme/app_themes.dart`; theme and sound settings are stored on the device.

**Backend (FastAPI)**
* **Database:** PostgreSQL in production, SQLite locally, via SQLAlchemy.
  Schema changes are **Alembic** migrations, applied automatically on startup.
* **AI:** OpenAI (`whisper-1` transcription, `gpt-4o` question generation and grading,
  `tts-1` voice, `text-embedding-3-small` embeddings), all in `backend/ai.py`.
* **Spaced repetition:** Leitner boxes in `backend/srs.py`.
* **Points and shop:** `backend/gamification.py` (scoring rules and sprite prices).
* **Ranked rating:** `backend/ranked.py` (rating rules, the rank ladder, rank-only sprites).
* **Weakness insight:** K-Means (`scikit-learn`) over embeddings of still-weak questions; the
  result is cached until that set of questions changes.

| Endpoint | Purpose |
| --- | --- |
| `POST /api/auth/register`, `POST /api/auth/login` | Accounts and JWTs |
| `GET /api/users/me` | Validate the stored token; points, streak, rating, rank and sprites |
| `GET /api/shop` | Sprite prices, rank-only sprites and what you own |
| `POST /api/shop/{id}/buy`, `POST /api/shop/{id}/equip` | Unlock or wear a sprite |
| `POST /api/sessions/start` | Upload the spoken summary, get questions |
| `POST /api/sessions/{id}/questions/{qid}/answer` | Upload an answer, get the grade, reply and voice |
| `POST /api/sessions/{id}/questions/{qid}/skip` | "I don't know" |
| `POST /api/sessions/daily-review` | Start (or resume) today's review |
| `GET /api/users/history` | Past sessions and the number of reviews due |
| `GET /api/users/weakness-insight` | Clustered weakness diagnosis |

### Prerequisites
* Flutter 3.44.1 (the version CI and release builds use)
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

### Screenshots
The images in `docs/screenshots/` are rendered from the real screens with sample data. After
changing the UI, regenerate them with:
```bash
flutter test tool/screenshots_test.dart
```

### Sprites and sounds
Both are generated from source rather than drawn in an editor:
```bash
flutter test tool/sprite_sheet_test.dart   # every pose, outfit and theme -> docs/sprites/sheet.png
python tool/generate_sfx.py                # chiptune effects -> assets/sfx/*.wav
```
To add an outfit, add a `SpriteSkin` to `lib/sprites/sprite_catalog.dart` and a price with the
same id to `SHOP` in `backend/gamification.py` (or a tier in `RANK_SPRITES` in
`backend/ranked.py` for a rank reward), then check it on the sprite sheet. The sheet also shows
every rank badge.

### CI/CD
* **CI** (`.github/workflows/ci.yml`): backend tests, `flutter analyze` and `flutter test` on
  every push to `main` and every pull request.
* **Release** (`.github/workflows/release.yml`): pushing a `v*` tag builds the Android `.apk` and
  the Windows build and attaches them to a GitHub Release.
