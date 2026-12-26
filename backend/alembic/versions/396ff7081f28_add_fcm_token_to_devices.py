"""add fcm token to devices

Revision ID: 396ff7081f28
Revises: 614999d931c4
Create Date: 2026-11-15 21:11:43.976948

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision: str = '396ff7081f28'
down_revision: Union[str, Sequence[str], None] = '614999d931c4'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    """Upgrade schema."""
    # batch mode: SQLite cannot ALTER TABLE to add a constraint directly.
    with op.batch_alter_table('devices') as batch_op:
        batch_op.add_column(sa.Column('fcm_token', sa.Text(), nullable=True))
        batch_op.create_unique_constraint('uq_devices_fcm_token', ['fcm_token'])


def downgrade() -> None:
    """Downgrade schema."""
    with op.batch_alter_table('devices') as batch_op:
        batch_op.drop_constraint('uq_devices_fcm_token', type_='unique')
        batch_op.drop_column('fcm_token')
