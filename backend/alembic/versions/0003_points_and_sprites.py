"""Answer strength, points, streaks and the student sprite shop.

Revision ID: 0003_points_and_sprites
Revises: 0002_turn_based_and_srs
Create Date: 2026-12-11
"""
from alembic import op
import sqlalchemy as sa

revision = "0003_points_and_sprites"
down_revision = "0002_turn_based_and_srs"
branch_labels = None
depends_on = None


def upgrade() -> None:
    with op.batch_alter_table("users") as batch:
        batch.add_column(sa.Column("points", sa.Integer(), nullable=False, server_default="0"))
        batch.add_column(sa.Column("lifetime_points", sa.Integer(), nullable=False, server_default="0"))
        batch.add_column(sa.Column("streak", sa.Integer(), nullable=False, server_default="0"))
        batch.add_column(sa.Column("owned_sprites", sa.Text(), nullable=False, server_default="student"))
        batch.add_column(sa.Column("active_sprite", sa.String(32), nullable=False, server_default="student"))

    with op.batch_alter_table("question_results") as batch:
        batch.add_column(sa.Column("strength", sa.Integer(), nullable=True))
        batch.add_column(sa.Column("points", sa.Integer(), nullable=False, server_default="0"))


def downgrade() -> None:
    with op.batch_alter_table("question_results") as batch:
        batch.drop_column("points")
        batch.drop_column("strength")

    with op.batch_alter_table("users") as batch:
        for column in ("active_sprite", "owned_sprites", "streak", "lifetime_points", "points"):
            batch.drop_column(column)
