from contextlib import asynccontextmanager
from pathlib import Path

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse, RedirectResponse
from fastapi.staticfiles import StaticFiles

from app.api.v1.router import api_router
from app.core.config import settings
from app.core.database import Base, SessionLocal, create_schema_engine
from app.simulator.generator import seed_database

ADMIN_WEB_DIR = Path(__file__).resolve().parent / "admin_web"


@asynccontextmanager
async def lifespan(_app: FastAPI):
    ddl_engine = create_schema_engine()
    try:
        Base.metadata.create_all(bind=ddl_engine)
    finally:
        ddl_engine.dispose()
    db = SessionLocal()
    try:
        seed_database(db, days=settings.simulation_seed_days)
    finally:
        db.close()
    yield


app = FastAPI(
    title="Moov Fibrétéo API",
    description="API backend de supervision fibre, diagnostic FibreSense, prévisions réseau et Box Virtuelle pour Moov Africa Côte d'Ivoire.",
    version="1.0.0",
    lifespan=lifespan,
)

origins = [o.strip() for o in settings.cors_origins.split(",") if o.strip()]
app.add_middleware(
    CORSMiddleware,
    allow_origins=origins or ["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(api_router, prefix=settings.api_v1_prefix)

if ADMIN_WEB_DIR.exists():
    app.mount("/admin/assets", StaticFiles(directory=ADMIN_WEB_DIR), name="admin_assets")


@app.get("/", include_in_schema=False)
def root_redirect() -> RedirectResponse:
    return RedirectResponse(url="/admin")


@app.get("/admin", include_in_schema=False)
def serve_admin_dashboard() -> FileResponse:
    return FileResponse(ADMIN_WEB_DIR / "index.html")


@app.get("/health", tags=["Système"])
def healthcheck() -> dict:
    return {"status": "ok", "service": settings.app_name}
