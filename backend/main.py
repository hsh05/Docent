import base64
import hashlib
import logging
import re
from contextlib import asynccontextmanager
from datetime import datetime, timezone
from typing import Optional

import numpy as np
from fastapi import Depends, FastAPI, File, HTTPException, UploadFile, status
from fastapi.security import OAuth2PasswordRequestForm
from sklearn.cluster import KMeans
from sqlalchemy.orm import Session

import ai
import gamification
import ranked
import models
import srs
from auth import create_access_token, get_current_user, get_password_hash, verify_password
from database import get_db
from migrations import run_migrations
from settings import DAILY_REVIEW_SIZE, MAX_ATTEMPTS, MAX_AUDIO_BYTES

logger = logging.getLogger("docent")

USERNAME_PATTERN = re.compile(r"^[A-Za-z0-9_.-]{3,32}$")
MIN_PASSWORD_LENGTH = 6
MIN_FAILURES_FOR_INSIGHT = 4


@asynccontextmanager
async def lifespan(_: FastAPI):
    run_migrations()
    yield


app = FastAPI(title="Docent API", lifespan=lifespan)


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

def utcnow() -> datetime:
    return datetime.now(timezone.utc)


def server_error(message: str) -> HTTPException:
    """Log the active exception and return a generic error (no internals leaked)."""
    logger.exception(message)
    return HTTPException(status_code=500, detail=message)


async def read_audio(upload: UploadFile) -> bytes:
    data = await upload.read(MAX_AUDIO_BYTES + 1)
    if len(data) > MAX_AUDIO_BYTES:
        raise HTTPException(status_code=413, detail="Recording is too long (25 MB max).")
    if not data:
        raise HTTPException(status_code=400, detail="The recording was empty.")
    return data


def question_payload(q: models.QuestionResult) -> dict:
    return {"id": q.id, "text": q.question_text}


def get_owned_session(db: Session, session_id: int, user: models.User) -> models.StudySession:
    session = db.get(models.StudySession, session_id)
    if session is None or session.user_id != user.id:
        raise HTTPException(status_code=404, detail="Session not found")
    return session


def next_unanswered(session: models.StudySession) -> Optional[models.QuestionResult]:
    return next((q for q in session.questions if q.answered_at is None), None)


def finalize_question(db: Session, question: models.QuestionResult, passed: bool, now: datetime) -> None:
    question.passed = passed
    question.answered_at = now
    if question.source_question_id is not None:
        original = db.get(models.QuestionResult, question.source_question_id)
        if original is not None:
            srs.record_review(original, passed, now)
    elif not passed:
        srs.enter(question, now)


def weak_questions_query(db: Session, user: models.User):
    """Failed study questions that are still in the review rotation (not yet mastered)."""
    return (
        db.query(models.QuestionResult)
        .join(models.StudySession, models.QuestionResult.session_id == models.StudySession.id)
        .filter(
            models.StudySession.user_id == user.id,
            models.QuestionResult.source_question_id.is_(None),
            models.QuestionResult.srs_box.is_not(None),
            models.QuestionResult.next_review_at.is_not(None),
        )
    )


# ---------------------------------------------------------------------------
# Health & auth
# ---------------------------------------------------------------------------

@app.get("/api/health")
def health_check():
    return {"status": "active"}


@app.post("/api/auth/register", status_code=status.HTTP_201_CREATED)
def register_user(form_data: OAuth2PasswordRequestForm = Depends(), db: Session = Depends(get_db)):
    username = form_data.username.strip()
    password = form_data.password

    if not USERNAME_PATTERN.match(username):
        raise HTTPException(
            status_code=400,
            detail="Username must be 3-32 characters: letters, numbers, '.', '_' or '-'.",
        )
    if len(password) < MIN_PASSWORD_LENGTH:
        raise HTTPException(status_code=400, detail=f"Password must be at least {MIN_PASSWORD_LENGTH} characters.")
    if len(password.encode("utf-8")) > 72:
        raise HTTPException(status_code=400, detail="Password must be 72 bytes or less.")

    if db.query(models.User).filter(models.User.username == username).first():
        raise HTTPException(status_code=400, detail="Username already registered")

    db.add(models.User(username=username, hashed_password=get_password_hash(password)))
    db.commit()
    return {"message": "User created successfully"}


@app.post("/api/auth/login")
def login(form_data: OAuth2PasswordRequestForm = Depends(), db: Session = Depends(get_db)):
    user = db.query(models.User).filter(models.User.username == form_data.username.strip()).first()
    if not user or not verify_password(form_data.password, user.hashed_password):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Incorrect username or password",
            headers={"WWW-Authenticate": "Bearer"},
        )
    return {"access_token": create_access_token(user.username), "token_type": "bearer", "user_id": user.id}


# ---------------------------------------------------------------------------
# Study sessions (turn-based)
# ---------------------------------------------------------------------------

@app.post("/api/sessions/start")
async def start_session(
    audio_file: UploadFile = File(...),
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    audio = await read_audio(audio_file)
    try:
        transcript = await ai.transcribe(audio, audio_file.filename or "summary.m4a")
    except Exception:
        raise server_error("Could not transcribe the recording.")

    if len(transcript.split()) < 5:
        raise HTTPException(status_code=422, detail="That summary was too short. Try explaining the topic in more detail.")

    try:
        questions = await ai.generate_questions(transcript)
    except Exception:
        raise server_error("Could not generate questions.")
    if not questions:
        raise HTTPException(status_code=422, detail="Couldn't find anything to ask about. Try a more detailed summary.")

    session = models.StudySession(user_id=current_user.id, topic_summary=transcript, kind=models.SESSION_KIND_STUDY)
    session.questions = [models.QuestionResult(question_text=q, position=i) for i, q in enumerate(questions)]
    db.add(session)
    db.commit()
    db.refresh(session)

    return {
        "session_id": session.id,
        "transcript_summary": transcript,
        "questions": [question_payload(q) for q in session.questions],
        "max_attempts": MAX_ATTEMPTS,
    }


def _answer_response(
    session: models.StudySession,
    question: models.QuestionResult,
    *,
    verdict: str,
    final: bool,
    spoken: str,
    transcript: str,
    feedback: str,
    audio: Optional[bytes],
    user: models.User,
    points_earned: int = 0,
    strength: Optional[int] = None,
    rating: Optional[dict] = None,
) -> dict:
    upcoming = next_unanswered(session) if final else None
    return {
        "question_id": question.id,
        "verdict": verdict,
        "passed": bool(question.passed),
        "final": final,
        "attempts": question.attempts,
        "max_attempts": MAX_ATTEMPTS,
        "reply": spoken,
        "transcript": transcript,
        "feedback": feedback,
        "next_question": question_payload(upcoming) if upcoming else None,
        "session_complete": final and upcoming is None,
        "audio_base64": base64.b64encode(audio).decode("ascii") if audio else None,
        "strength": strength,
        "points_earned": points_earned,
        "first_try": question.attempts == 1,
        "rating_change": rating,
        **gamification.profile(user),
    }


def _get_open_question(db: Session, session: models.StudySession, question_id: int) -> models.QuestionResult:
    question = db.get(models.QuestionResult, question_id)
    if question is None or question.session_id != session.id:
        raise HTTPException(status_code=404, detail="Question not found")
    if question.answered_at is not None:
        raise HTTPException(status_code=409, detail="This question has already been graded.")
    return question


@app.post("/api/sessions/{session_id}/questions/{question_id}/answer")
async def answer_question(
    session_id: int,
    question_id: int,
    audio_file: UploadFile = File(...),
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    session = get_owned_session(db, session_id, current_user)
    question = _get_open_question(db, session, question_id)
    audio = await read_audio(audio_file)

    # Review questions are judged against the material of the original session.
    topic = session.topic_summary or ""
    if question.source_question_id is not None:
        original = db.get(models.QuestionResult, question.source_question_id)
        if original is not None and original.session is not None:
            topic = original.session.topic_summary or topic

    is_retry = question.attempts > 0
    is_last_attempt = question.attempts + 1 >= MAX_ATTEMPTS

    try:
        transcript = await ai.transcribe(audio, audio_file.filename or "answer.m4a")
        grade = await ai.evaluate_answer(
            topic_summary=topic,
            question=question.question_text,
            answer=transcript,
            is_last_attempt=is_last_attempt,
            previous_answer=question.answer_transcript if is_retry else None,
            previous_gap=question.feedback if is_retry else None,
        )
    except Exception:
        raise server_error("Could not evaluate the answer.")

    now = utcnow()
    question.attempts += 1
    question.answer_transcript = transcript
    question.feedback = grade["feedback"] or None

    question.strength = grade.get("strength")

    passed = grade["verdict"] == "correct"
    follow_up = grade["follow_up"]
    # A wrong answer only gets another try if there are tries left and a follow-up to ask.
    final = passed or is_last_attempt or not follow_up
    points_earned = 0
    if final:
        finalize_question(db, question, passed, now)
        points_earned = gamification.award(
            current_user, question,
            passed=passed, first_try=question.attempts == 1,
            strength=question.strength, is_review=question.source_question_id is not None,
        )
    rating = ranked.rate_session(current_user, session) if final else None
    db.commit()
    db.refresh(session)

    spoken = grade["reply"]
    if not final:
        spoken = f"{spoken} {follow_up}"
    else:
        upcoming = next_unanswered(session)
        if upcoming is not None:
            spoken = f"{spoken} Next question: {upcoming.question_text}"

    try:
        audio_reply = await ai.speak(spoken)
    except Exception:
        logger.exception("Text-to-speech failed; returning text only.")
        audio_reply = None

    return _answer_response(
        session, question,
        verdict=grade["verdict"], final=final, spoken=spoken,
        transcript=transcript, feedback=grade["feedback"], audio=audio_reply,
        user=current_user, points_earned=points_earned, strength=question.strength, rating=rating,
    )


@app.post("/api/sessions/{session_id}/questions/{question_id}/skip")
def skip_question(
    session_id: int,
    question_id: int,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    session = get_owned_session(db, session_id, current_user)
    question = _get_open_question(db, session, question_id)

    question.attempts = max(question.attempts, 1)
    question.feedback = question.feedback or "Skipped."
    finalize_question(db, question, False, utcnow())
    gamification.award(current_user, question, passed=False, first_try=False, strength=None, is_review=False)
    rating = ranked.rate_session(current_user, session)
    db.commit()
    db.refresh(session)

    upcoming = next_unanswered(session)
    spoken = "No worries, we'll come back to that one in a review."
    if upcoming is not None:
        spoken = f"{spoken} Next question: {upcoming.question_text}"

    return _answer_response(
        session, question,
        verdict="skipped", final=True, spoken=spoken,
        transcript="", feedback=question.feedback, audio=None, user=current_user, rating=rating,
    )


# ---------------------------------------------------------------------------
# Spaced repetition
# ---------------------------------------------------------------------------

@app.post("/api/sessions/daily-review")
async def start_daily_review(
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    # Resume an unfinished review instead of creating duplicates.
    open_review = (
        db.query(models.StudySession)
        .filter(
            models.StudySession.user_id == current_user.id,
            models.StudySession.kind == models.SESSION_KIND_REVIEW,
        )
        .order_by(models.StudySession.id.desc())
        .first()
    )
    if open_review is not None:
        remaining = [q for q in open_review.questions if q.answered_at is None]
        if remaining:
            return {
                "session_id": open_review.id,
                "transcript_summary": open_review.topic_summary,
                "questions": [question_payload(q) for q in remaining],
                "max_attempts": MAX_ATTEMPTS,
                "due_count": len(remaining),
            }

    due = (
        weak_questions_query(db, current_user)
        .filter(models.QuestionResult.next_review_at <= utcnow())
        .order_by(models.QuestionResult.next_review_at.asc())
        .limit(DAILY_REVIEW_SIZE)
        .all()
    )
    if not due:
        upcoming = weak_questions_query(db, current_user).order_by(models.QuestionResult.next_review_at.asc()).first()
        return {
            "message": "You're all caught up! Nothing is due for review right now.",
            "next_due_at": upcoming.next_review_at.isoformat() if upcoming else None,
            "session_id": None,
            "questions": [],
        }

    try:
        rewritten = await ai.rephrase_for_review([q.question_text for q in due])
    except Exception:
        raise server_error("Could not build today's review.")

    session = models.StudySession(
        user_id=current_user.id,
        topic_summary=f"Daily review ({utcnow().strftime('%b %d')})",
        kind=models.SESSION_KIND_REVIEW,
    )
    session.questions = [
        models.QuestionResult(question_text=text, position=i, source_question_id=original.id)
        for i, (text, original) in enumerate(zip(rewritten, due))
    ]
    db.add(session)
    db.commit()
    db.refresh(session)

    return {
        "session_id": session.id,
        "transcript_summary": session.topic_summary,
        "questions": [question_payload(q) for q in session.questions],
        "max_attempts": MAX_ATTEMPTS,
        "due_count": len(due),
    }


# ---------------------------------------------------------------------------
# Progress
# ---------------------------------------------------------------------------

@app.get("/api/users/me")
def get_me(current_user: models.User = Depends(get_current_user)):
    return {"id": current_user.id, "username": current_user.username, **gamification.profile(current_user)}


# ---------------------------------------------------------------------------
# Sprite shop
# ---------------------------------------------------------------------------

def _shop_item(item_id: str) -> Optional[int]:
    """The price of a sprite, or None for one that is unlocked by rank."""
    if item_id in ranked.RANK_SPRITES:
        return None
    if item_id not in gamification.SHOP:
        raise HTTPException(status_code=404, detail="No such sprite.")
    return gamification.SHOP[item_id]


@app.get("/api/shop")
def get_shop(current_user: models.User = Depends(get_current_user)):
    owned = set(gamification.owned(current_user))
    return {
        **gamification.profile(current_user),
        "items": [
            *({"id": i, "price": p, "owned": i in owned, "rank": None} for i, p in gamification.SHOP.items()),
            *({"id": i, "price": None, "owned": i in owned, "rank": tier} for i, tier in ranked.RANK_SPRITES.items()),
        ],
    }


@app.post("/api/shop/{item_id}/buy")
def buy_sprite(item_id: str, current_user: models.User = Depends(get_current_user), db: Session = Depends(get_db)):
    price = _shop_item(item_id)
    if price is None:
        raise HTTPException(status_code=400, detail=f"Reach {ranked.RANK_SPRITES[item_id].capitalize()} to unlock this one.")
    owned = gamification.owned(current_user)
    if item_id in owned:
        raise HTTPException(status_code=409, detail="You already own this sprite.")
    if (current_user.points or 0) < price:
        raise HTTPException(status_code=400, detail="Not enough points yet.")
    current_user.points -= price
    bought = [s for s in (current_user.owned_sprites or "").split(",") if s]
    current_user.owned_sprites = ",".join([*bought, item_id])
    current_user.active_sprite = item_id  # wear it straight away
    db.commit()
    return gamification.profile(current_user)


@app.post("/api/shop/{item_id}/equip")
def equip_sprite(item_id: str, current_user: models.User = Depends(get_current_user), db: Session = Depends(get_db)):
    _shop_item(item_id)
    if item_id not in gamification.owned(current_user):
        tier = ranked.RANK_SPRITES.get(item_id)
        detail = f"Reach {tier.capitalize()} to unlock this one." if tier else "Buy this sprite first."
        raise HTTPException(status_code=403, detail=detail)
    current_user.active_sprite = item_id
    db.commit()
    return gamification.profile(current_user)


@app.get("/api/users/history")
def get_user_history(
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    sessions = (
        db.query(models.StudySession)
        .filter(models.StudySession.user_id == current_user.id)
        .order_by(models.StudySession.created_at.desc(), models.StudySession.id.desc())
        .all()
    )

    history = []
    for session in sessions:
        total = len(session.questions)
        answered = sum(1 for q in session.questions if q.answered_at is not None)
        passed = sum(1 for q in session.questions if q.passed)
        summary = session.topic_summary or ""
        history.append({
            "session_id": session.id,
            "kind": session.kind,
            "date": session.created_at.strftime("%b %d, %Y") if session.created_at else "",
            "topic_preview": summary[:80] + "..." if len(summary) > 80 else summary,
            "score": (passed / total * 100) if total else 0,
            "passed": passed,
            "answered": answered,
            "total": total,
            "points": sum(q.points or 0 for q in session.questions),
            "rating_delta": session.rating_delta,
        })

    due_count = (
        weak_questions_query(db, current_user)
        .filter(models.QuestionResult.next_review_at <= utcnow())
        .count()
    )
    return {"history": history, "due_reviews": due_count}


@app.get("/api/users/weakness-insight")
async def get_weakness_insight(
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    weak = weak_questions_query(db, current_user).order_by(models.QuestionResult.id).all()
    if len(weak) < MIN_FAILURES_FOR_INSIGHT:
        return {"insight": "Keep studying! A few more missed questions are needed to spot a pattern."}

    # Only pay for embeddings + a diagnosis when the set of weak questions changes.
    cache_key = hashlib.sha1(",".join(str(q.id) for q in weak).encode()).hexdigest()
    if current_user.insight_key == cache_key and current_user.insight_text:
        return {"insight": current_user.insight_text}

    texts = [q.question_text for q in weak]
    try:
        embeddings = np.array(await ai.embed(texts))
        n_clusters = min(3, len(texts) // 2)
        labels = KMeans(n_clusters=n_clusters, random_state=42, n_init="auto").fit(embeddings).labels_
        largest = int(np.argmax(np.bincount(labels)))
        cluster = [t for t, label in zip(texts, labels) if label == largest]
        insight = await ai.diagnose_weakness(cluster)
    except Exception:
        raise server_error("Failed to calculate weakness clusters.")

    current_user.insight_text = insight
    current_user.insight_key = cache_key
    db.commit()
    return {"insight": insight}
