from datetime import datetime, timedelta, timezone

import models
import srs

NOW = datetime(2026, 1, 1, tzinfo=timezone.utc)


def test_enter_is_due_immediately():
    q = models.QuestionResult()
    srs.enter(q, NOW)
    assert q.srs_box == 0 and q.next_review_at == NOW


def test_passing_climbs_boxes_until_mastered():
    q = models.QuestionResult()
    srs.enter(q, NOW)
    for box, days in enumerate(srs.INTERVAL_DAYS[1:], start=1):
        srs.record_review(q, True, NOW)
        assert q.srs_box == box
        assert q.next_review_at == NOW + timedelta(days=days)
    srs.record_review(q, True, NOW)
    assert q.next_review_at is None  # mastered


def test_failing_resets_to_first_box():
    q = models.QuestionResult(srs_box=3, next_review_at=NOW)
    srs.record_review(q, False, NOW)
    assert q.srs_box == 0
    assert q.next_review_at == NOW + timedelta(days=srs.INTERVAL_DAYS[0])
