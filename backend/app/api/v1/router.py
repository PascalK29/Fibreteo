from fastapi import APIRouter

from app.api.v1 import admin, alerts, diagnostics, predictions, virtual_box, zones

api_router = APIRouter()
api_router.include_router(zones.router)
api_router.include_router(diagnostics.router)
api_router.include_router(predictions.router)
api_router.include_router(alerts.router)
api_router.include_router(admin.router)
api_router.include_router(virtual_box.router)
