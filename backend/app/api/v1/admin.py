from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.engine.anomaly_detector import evaluate_zone_anomalies
from app.models import Technician, TelemetryMetric, Zone
from app.schemas.admin import (
    AdminOverviewOut,
    AssignTechnicianRequest,
    InterventionOut,
    ZoneStatsRowOut,
)
from app.services.dispatch_service import (
    assign_technician,
    get_admin_overview,
    get_zone_statistics,
)
from app.simulator.generator import run_simulation_tick

router = APIRouter(prefix="/admin", tags=["Administration Moov"])


@router.get("/overview", response_model=AdminOverviewOut)
def read_admin_overview(db: Session = Depends(get_db)) -> AdminOverviewOut:
    return get_admin_overview(db)


@router.get("/stats/zones", response_model=list[ZoneStatsRowOut])
def read_zones_stats(db: Session = Depends(get_db)) -> list[ZoneStatsRowOut]:
    return get_zone_statistics(db)


@router.get("/technicians")
def read_technicians(db: Session = Depends(get_db)) -> list[dict]:
    zones = {z.id: z.name for z in db.scalars(select(Zone)).all()}
    techs = db.scalars(select(Technician).order_by(Technician.id.asc())).all()
    return [
        {
            "id": t.id,
            "full_name": t.full_name,
            "phone_number": t.phone_number,
            "team_name": t.team_name,
            "base_zone_name": zones.get(t.base_zone_id, "Abidjan"),
            "specialty": t.specialty,
            "availability_status": t.availability_status,
            "active_interventions": t.active_interventions,
        }
        for t in techs
    ]


@router.post("/interventions/assign", response_model=InterventionOut)
def create_intervention_assignment(
    payload: AssignTechnicianRequest,
    db: Session = Depends(get_db),
) -> InterventionOut:
    try:
        return assign_technician(db, alert_id=payload.alert_id, technician_id=payload.technician_id)
    except ValueError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc


@router.post("/simulate/tick")
def trigger_simulation_tick(db: Session = Depends(get_db)) -> dict:
    updated = run_simulation_tick(db)
    anomalies_detected: list[dict] = []
    for zone in db.scalars(select(Zone)).all():
        history = list(
            db.scalars(
                select(TelemetryMetric)
                .where(TelemetryMetric.zone_id == zone.id)
                .order_by(TelemetryMetric.recorded_at.desc())
                .limit(72)
            ).all()
        )
        if len(history) >= 2:
            latest = history[0]
            res = evaluate_zone_anomalies(history[1:], latest)
            if res["is_anomaly"]:
                anomalies_detected.append({"zone": zone.name, **res})
    return {
        "updated_zones": len(updated),
        "anomalies": anomalies_detected,
        "snapshot": updated,
    }
