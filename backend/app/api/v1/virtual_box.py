from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.schemas.virtual_box import VirtualBoxStatusOut, VirtualBoxToggleRequest
from app.services.virtual_box_service import get_virtual_box_status, toggle_virtual_box

router = APIRouter(prefix="/virtual-box", tags=["Box Virtuelle (Phase 2)"])


@router.get("/status", response_model=VirtualBoxStatusOut)
def read_virtual_box_status(
    subscriber_id: int = Query(default=1, ge=1),
    zone_slug: str | None = Query(default=None),
    db: Session = Depends(get_db),
) -> VirtualBoxStatusOut:
    try:
        return get_virtual_box_status(db, subscriber_id=subscriber_id, zone_slug=zone_slug)
    except ValueError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc


@router.post("/toggle", response_model=VirtualBoxStatusOut)
def update_virtual_box_state(
    payload: VirtualBoxToggleRequest,
    db: Session = Depends(get_db),
) -> VirtualBoxStatusOut:
    try:
        return toggle_virtual_box(db, payload)
    except ValueError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc
