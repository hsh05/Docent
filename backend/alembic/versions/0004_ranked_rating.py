"""Ranked rating.

Revision ID: 0004_ranked_rating
Revises: 0003_points_and_sprites
Create Date: 2026-12-11
"""
from alembic import op
import sqlalchemy as sa

revision = "0004_ranked_rating"
down_revision = "0003_points_and_sprites"
branch_labels = None
depends_on = None


def upgrade() -> None:
    with op.batch_alter_table("users") as batch:
        batch.add_column(sa.Column("rating", sa.Integer(), nullable=False, server_default="0"))
        batch.add_column(sa.Column("peak_rating", sa.Integer(), nullable=False, server_default="0"))

    with op.batch_alter_table("study_sessions") as batch:
        batch.add_column(sa.Column("rating_delta", sa.Integer(), nullable=True))


def downgrade() -> None:
    with op.batch_alter_table("study_sessions") as batch:
        batch.drop_column("rating_delta")

    with op.batch_alter_table("users") as batch:
        batch.drop_column("peak_rating")
        batch.drop_column("rating")
