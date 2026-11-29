"""Persist the editable Flutter itinerary on its authenticated trip."""

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import JSONB

revision = "0003"
down_revision = "0002"
branch_labels = None
depends_on = None


def upgrade():
    op.add_column("trips", sa.Column("client_itinerary", JSONB))


def downgrade():
    op.drop_column("trips", "client_itinerary")
