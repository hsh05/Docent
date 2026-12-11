"""Ranked rating: a skill rating that moves after every finished study session.

Each question in the session scores 0-10:
  passed first try -> strength, passed after the follow-up -> 70% of strength,
  failed -> 50% of strength, skipped -> 0.
The session's performance is the average. The rating moves by how far that is
from what is expected at the player's rating (higher ranks expect more):
  expected = min(9, 4 + rating / 300)
  change   = round(10 x (performance - expected) x min(1, questions / 5)),
             kept between -35 and +40, and the rating never drops below 0.

Ranks: Bronze, Silver, Gold, Platinum and Diamond, each with divisions III, II
and I of 100 rating each (Bronze III starts at 0), then Master from 1500.
Reaching a tier for the first time unlocks its exclusive sprite for good.
Daily reviews do not change the rating.
"""
from typing import Optional

import models

TIERS = ["bronze", "silver", "gold", "platinum", "diamond"]
DIVISION_SIZE = 100
DIVISIONS = 3
MASTER_AT = len(TIERS) * DIVISIONS * DIVISION_SIZE  # 1500
ROMAN = {3: "III", 2: "II", 1: "I"}

K = 10
MAX_GAIN = 40
MAX_LOSS = 35
FULL_WEIGHT_QUESTIONS = 5

# Sprites that cannot be bought: reaching the tier unlocks them.
RANK_SPRITES = {"laurel": "gold", "knight": "diamond", "dragon": "master"}
TIER_ORDER = [*TIERS, "master"]


def rank(rating: int) -> dict:
    """The rank for a rating, with where the current division starts and the next one begins."""
    rating = max(0, rating)
    if rating >= MASTER_AT:
        return {"tier": "master", "division": 0, "name": "Master", "floor": MASTER_AT, "next_at": None}
    step = rating // DIVISION_SIZE
    tier = TIERS[step // DIVISIONS]
    division = DIVISIONS - step % DIVISIONS
    return {
        "tier": tier,
        "division": division,
        "name": f"{tier.capitalize()} {ROMAN[division]}",
        "floor": step * DIVISION_SIZE,
        "next_at": (step + 1) * DIVISION_SIZE,
    }


def question_score(question: models.QuestionResult) -> float:
    if question.strength is None:  # skipped or never answered
        return 0.0
    if question.passed:
        return question.strength * (1.0 if question.attempts <= 1 else 0.7)
    return question.strength * 0.5


def expected(rating: int) -> float:
    return min(9.0, 4.0 + rating / 300)


def rating_change(rating: int, scores: list[float]) -> int:
    if not scores:
        return 0
    performance = sum(scores) / len(scores)
    weight = min(1.0, len(scores) / FULL_WEIGHT_QUESTIONS)
    change = round(K * (performance - expected(rating)) * weight)
    change = max(-MAX_LOSS, min(MAX_GAIN, change))
    return max(change, -rating)  # never below 0


def tier_reached(tier: str, peak_rating: int) -> bool:
    return TIER_ORDER.index(rank(peak_rating)["tier"]) >= TIER_ORDER.index(tier)


def unlocked_rank_sprites(user: models.User) -> list[str]:
    return [s for s, tier in RANK_SPRITES.items() if tier_reached(tier, user.peak_rating or 0)]


def rate_session(user: models.User, session: models.StudySession) -> Optional[dict]:
    """Apply the rating change for a study session whose questions are all
    final. Returns what changed, or None if the session doesn't count (a review,
    still open, or already rated)."""
    if session.kind != models.SESSION_KIND_STUDY or session.rating_delta is not None:
        return None
    if any(q.answered_at is None for q in session.questions):
        return None

    before = user.rating or 0
    unlocked_before = set(unlocked_rank_sprites(user))
    delta = rating_change(before, [question_score(q) for q in session.questions])
    after = before + delta

    session.rating_delta = delta
    user.rating = after
    user.peak_rating = max(user.peak_rating or 0, after)

    rank_before, rank_after = rank(before), rank(after)
    return {
        "before": before,
        "after": after,
        "delta": delta,
        "rank_before": rank_before,
        "rank_after": rank_after,
        "ranked_up": after > before and rank_after["name"] != rank_before["name"],
        "unlocked_sprites": [s for s in unlocked_rank_sprites(user) if s not in unlocked_before],
    }


def profile(user: models.User) -> dict:
    rating = user.rating or 0
    return {"rating": rating, "peak_rating": user.peak_rating or 0, "rank": rank(rating)}
