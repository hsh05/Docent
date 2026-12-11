"""Server-side questions, attempts, spaced repetition and insight caching.

Revision ID: 0002_turn_based_and_srs
Revises: 0001_baseline
Create Date: 2026-12-11
"""
from alembic import op
import sqlalchemy as sa

revision = "0002_turn_based_and_srs"
down_revision = "0001_baseline"
branch_labels = None
depends_on = None


def upgrade() -> None:
    with op.batch_alter_table("users") as batch:
        batch.add_column(sa.Column("insight_text", sa.Text(), nullable=True))
        batch.add_column(sa.Column("insight_key", sa.String(64), nullable=True))

    with op.batch_alter_table("study_sessions") as batch:
        batch.add_column(sa.Column("kind", sa.String(16), nullable=False, server_default="study"))

    with op.batch_alter_table("question_results") as batch:
        batch.add_column(sa.Column("position", sa.Integer(), nullable=False, server_default="0"))
        batch.add_column(sa.Column("attempts", sa.Integer(), nullable=False, server_default="0"))
        batch.add_column(sa.Column("answered_at", sa.DateTime(timezone=True), nullable=True))
        batch.add_column(sa.Column("answer_transcript", sa.Text(), nullable=True))
        batch.add_column(sa.Column("feedback", sa.Text(), nullable=True))
        batch.add_column(sa.Column("srs_box", sa.Integer(), nullable=True))
        batch.add_column(sa.Column("next_review_at", sa.DateTime(timezone=True), nullable=True))
        batch.add_column(sa.Column("source_question_id", sa.Integer(), nullable=True))
        batch.create_foreign_key(
            "fk_question_results_source_question_id",
            "question_results",
            ["source_question_id"],
            ["id"],
        )

    # Existing rows were only ever written once an answer had been graded.
    op.execute("UPDATE question_results SET position = id, attempts = 1, answered_at = CURRENT_TIMESTAMP")
    # Put previously failed questions into the review rotation, due now.
    op.execute(
        "UPDATE question_results SET srs_box = 0, next_review_at = CURRENT_TIMESTAMP "
        "WHERE passed IS NULL OR passed = false"
    )
    op.execute("UPDATE question_results SET passed = false WHERE passed IS NULL")
    op.execute("UPDATE study_sessions SET kind = 'review' WHERE topic_summary LIKE 'Daily Spaced Repetition Review%'")


def downgrade() -> None:
    with op.batch_alter_table("question_results") as batch:
        batch.drop_constraint("fk_question_results_source_question_id", type_="foreignkey")
        for column in (
            "source_question_id", "next_review_at", "srs_box", "feedback",
            "answer_transcript", "answered_at", "attempts", "position",
        ):
            batch.drop_column(column)
    with op.batch_alter_table("study_sessions") as batch:
        batch.drop_column("kind")
    with op.batch_alter_table("users") as batch:
        batch.drop_column("insight_key")
        batch.drop_column("insight_text")
