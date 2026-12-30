import sys
from pathlib import Path

BACKEND_DIR = Path(__file__).resolve().parents[1]
if str(BACKEND_DIR) not in sys.path:
    sys.path.insert(0, str(BACKEND_DIR))

from app.core.config import settings  # noqa: E402
from app.core.database import Base, SessionLocal, create_schema_engine  # noqa: E402
from app.simulator.generator import seed_database  # noqa: E402


def main() -> None:
    ddl_engine = create_schema_engine()
    try:
        Base.metadata.create_all(bind=ddl_engine)
    finally:
        ddl_engine.dispose()
    db = SessionLocal()
    try:
        summary = seed_database(db, days=settings.simulation_seed_days)
        print("Initialisation des données simulées terminée :", summary)
    finally:
        db.close()


if __name__ == "__main__":
    main()
