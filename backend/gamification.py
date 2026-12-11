"""Points for answers and the student sprite shop.

Points for a graded answer:
  strength (0-10) x 10 on the first try, x 5 after the follow-up question.
  First-try correct answers in a row raise a streak bonus: +20% per answer
  already in the streak, up to double points.
  Passing a review question is worth 1.5x.
  Skipped questions earn nothing and end the streak.
"""
from typing import Optional

import models
import ranked

FIRST_TRY_RATE = 10
FOLLOW_UP_RATE = 5
STREAK_STEP = 0.2
MAX_STREAK_MULTIPLIER = 2.0
REVIEW_MULTIPLIER = 1.5

DEFAULT_SPRITE = "student"

# Sprite id -> price. The art lives in the app (lib/sprites/); ids must match.
SHOP = {
    "student": 0,
    "beanie": 150,
    "headphones": 250,
    "gradcap": 400,
    "labcoat": 500,
    "wizard": 600,
    "crown": 1000,
    "robot": 1200,
    "cat": 1500,
    "ghost": 2000,
}


def streak_multiplier(streak_before: int) -> float:
    return min(MAX_STREAK_MULTIPLIER, 1 + STREAK_STEP * streak_before)


def award(user: models.User, question: models.QuestionResult, *, passed: bool, first_try: bool,
          strength: Optional[int], is_review: bool) -> int:
    """Score a question that has just been graded final, update the user's
    balance and streak, and return the points earned."""
    if strength is None:  # skipped
        user.streak = 0
        question.points = 0
        return 0

    points = strength * (FIRST_TRY_RATE if first_try else FOLLOW_UP_RATE)
    if passed and first_try:
        points *= streak_multiplier(user.streak or 0)
        user.streak = (user.streak or 0) + 1
    else:
        user.streak = 0
    if passed and is_review:
        points *= REVIEW_MULTIPLIER

    earned = int(round(points))
    question.points = earned
    user.points = (user.points or 0) + earned
    user.lifetime_points = (user.lifetime_points or 0) + earned
    return earned


def owned(user: models.User) -> list[str]:
    """Bought sprites plus the ones unlocked by rank."""
    ids = [s for s in (user.owned_sprites or "").split(",") if s]
    if DEFAULT_SPRITE not in ids:
        ids = [DEFAULT_SPRITE, *ids]
    return [*ids, *(s for s in ranked.unlocked_rank_sprites(user) if s not in ids)]


def profile(user: models.User) -> dict:
    return {
        "points": user.points or 0,
        "lifetime_points": user.lifetime_points or 0,
        "streak": user.streak or 0,
        "active_sprite": user.active_sprite or DEFAULT_SPRITE,
        "owned_sprites": owned(user),
        **ranked.profile(user),
    }
