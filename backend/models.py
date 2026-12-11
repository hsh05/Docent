from sqlalchemy import Boolean, Column, DateTime, ForeignKey, Integer, String, Text
from sqlalchemy.orm import relationship
from sqlalchemy.sql import func

from database import Base

SESSION_KIND_STUDY = "study"
SESSION_KIND_REVIEW = "review"


class User(Base):
    __tablename__ = "users"

    id = Column(Integer, primary_key=True, index=True)
    username = Column(String, unique=True, index=True)
    hashed_password = Column(String)
    created_at = Column(DateTime(timezone=True), server_default=func.now())

    # Cached weakness diagnosis, recomputed only when the set of weak questions changes.
    insight_text = Column(Text, nullable=True)
    insight_key = Column(String(64), nullable=True)

    # Gamification: points to spend in the sprite shop, the current run of
    # first-try correct answers, and the student sprites the user owns.
    points = Column(Integer, nullable=False, default=0, server_default="0")
    lifetime_points = Column(Integer, nullable=False, default=0, server_default="0")
    streak = Column(Integer, nullable=False, default=0, server_default="0")
    owned_sprites = Column(Text, nullable=False, default="student", server_default="student")  # comma-separated ids
    active_sprite = Column(String(32), nullable=False, default="student", server_default="student")

    # Ranked: skill rating moved by each finished study session (see ranked.py).
    rating = Column(Integer, nullable=False, default=0, server_default="0")
    peak_rating = Column(Integer, nullable=False, default=0, server_default="0")

    sessions = relationship("StudySession", back_populates="owner")


class StudySession(Base):
    __tablename__ = "study_sessions"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"))
    topic_summary = Column(Text)
    kind = Column(String(16), nullable=False, default=SESSION_KIND_STUDY, server_default=SESSION_KIND_STUDY)
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    rating_delta = Column(Integer, nullable=True)  # set once a finished study session is rated

    owner = relationship("User", back_populates="sessions")
    questions = relationship(
        "QuestionResult",
        back_populates="session",
        cascade="all, delete-orphan",
        order_by="QuestionResult.position",
    )


class QuestionResult(Base):
    """One question in a session, together with how the user did on it."""

    __tablename__ = "question_results"

    id = Column(Integer, primary_key=True, index=True)
    session_id = Column(Integer, ForeignKey("study_sessions.id"))
    question_text = Column(Text)
    position = Column(Integer, nullable=False, default=0, server_default="0")

    passed = Column(Boolean, default=False)
    attempts = Column(Integer, nullable=False, default=0, server_default="0")
    answered_at = Column(DateTime(timezone=True), nullable=True)  # set once the result is final
    answer_transcript = Column(Text, nullable=True)
    feedback = Column(Text, nullable=True)  # what the answer was missing
    strength = Column(Integer, nullable=True)  # 0-10, from the grader; None if skipped
    points = Column(Integer, nullable=False, default=0, server_default="0")

    # Spaced repetition (Leitner boxes). Only set on questions from study sessions
    # that were failed; next_review_at is None once the concept is mastered.
    srs_box = Column(Integer, nullable=True)
    next_review_at = Column(DateTime(timezone=True), nullable=True)

    # For questions in a review session: the original question being reviewed.
    source_question_id = Column(Integer, ForeignKey("question_results.id"), nullable=True)

    session = relationship("StudySession", back_populates="questions")
