"""Leitner-style spaced repetition for failed questions.

A question failed in a study session enters box 0 and is due right away.
Each time its review is passed it moves up a box and the gap before the next
review grows; failing a review sends it back to box 0. Passing the last box
marks it mastered (next_review_at = None).
"""
from datetime import datetime, timedelta

import models

# Days to wait before the next review, indexed by the box the question is in.
INTERVAL_DAYS = [1, 3, 7, 16, 35]


def enter(question: models.QuestionResult, now: datetime) -> None:
    """A question was just failed in a study session."""
    question.srs_box = 0
    question.next_review_at = now


def record_review(original: models.QuestionResult, passed: bool, now: datetime) -> None:
    """A review of `original` was just graded."""
    if not passed:
        original.srs_box = 0
        original.next_review_at = now + timedelta(days=INTERVAL_DAYS[0])
        return

    box = (original.srs_box or 0) + 1
    original.srs_box = box
    if box >= len(INTERVAL_DAYS):
        original.next_review_at = None  # mastered
    else:
        original.next_review_at = now + timedelta(days=INTERVAL_DAYS[box])
