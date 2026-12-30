from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.schemas.alert import AlertOut, NotifyClientsResponseOut
from app.services.dispatch_service import list_alerts, notify_alert_clients

router = APIRouter(prefix="/alerts", tags=["Alertes Réseau"])


@router.get("", response_model=list[AlertOut])
def read_alerts(
    zone_slug: str | None = Query(default=None),
    include_resolved: bool = Query(default=False),
    db: Session = Depends(get_db),
) -> list[AlertOut]:
    return list_alerts(db, zone_slug=zone_slug, include_resolved=include_resolved)


@router.post("/{alert_id}/notify-clients", response_model=NotifyClientsResponseOut)
def trigger_client_notification(
    alert_id: int,
    db: Session = Depends(get_db),
) -> NotifyClientsResponseOut:
    try:
        return notify_alert_clients(db, alert_id)
    except ValueError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc
