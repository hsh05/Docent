"""Baseline: the schema that create_all() used to build.

Existing databases already have these tables, so each one is only created if missing.

Revision ID: 0001_baseline
Revises:
Create Date: 2026-12-11
"""
from alembic import op
import sqlalchemy as sa

revision = "0001_baseline"
down_revision = None
branch_labels = None
depends_on = None


def upgrade() -> None:
    existing = set(sa.inspect(op.get_bind()).get_table_names())

    if "users" not in existing:
        op.create_table(
            "users",
            sa.Column("id", sa.Integer(), primary_key=True),
            sa.Column("username", sa.String()),
            sa.Column("hashed_password", sa.String()),
            sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now()),
        )
        op.create_index("ix_users_id", "users", ["id"])
        op.create_index("ix_users_username", "users", ["username"], unique=True)

    if "study_sessions" not in existing:
        op.create_table(
            "study_sessions",
            sa.Column("id", sa.Integer(), primary_key=True),
            sa.Column("user_id", sa.Integer(), sa.ForeignKey("users.id")),
            sa.Column("topic_summary", sa.Text()),
            sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now()),
        )
        op.create_index("ix_study_sessions_id", "study_sessions", ["id"])

    if "question_results" not in existing:
        op.create_table(
            "question_results",
            sa.Column("id", sa.Integer(), primary_key=True),
            sa.Column("session_id", sa.Integer(), sa.ForeignKey("study_sessions.id")),
            sa.Column("question_text", sa.Text()),
            sa.Column("passed", sa.Boolean()),
        )
        op.create_index("ix_question_results_id", "question_results", ["id"])


def downgrade() -> None:
    op.drop_table("question_results")
    op.drop_table("study_sessions")
    op.drop_table("users")
