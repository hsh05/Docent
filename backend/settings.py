"""Central configuration, read once from the environment (and a local .env file)."""
import os

from dotenv import load_dotenv

load_dotenv()

DATABASE_URL = os.getenv("DATABASE_URL", "sqlite:///./docent.db")
if DATABASE_URL.startswith("postgres://"):
    DATABASE_URL = DATABASE_URL.replace("postgres://", "postgresql://", 1)

IS_SQLITE = DATABASE_URL.startswith("sqlite")

OPENAI_API_KEY = os.getenv("OPENAI_API_KEY")

_DEV_SECRET = "insecure-local-development-secret"
SECRET_KEY = os.getenv("SECRET_KEY") or ""
if not SECRET_KEY:
    if not IS_SQLITE:
        # Refuse to sign tokens with a publicly known key on a real database.
        raise RuntimeError("SECRET_KEY must be set when using a non-SQLite database.")
    SECRET_KEY = _DEV_SECRET

ACCESS_TOKEN_EXPIRE_MINUTES = 60 * 24 * 7  # one week

# OpenAI's transcription endpoint rejects uploads above 25 MB.
MAX_AUDIO_BYTES = 25 * 1024 * 1024

# How many times a user may answer one question before it is graded final.
MAX_ATTEMPTS = 2

# How many due questions a single daily review contains.
DAILY_REVIEW_SIZE = 5
