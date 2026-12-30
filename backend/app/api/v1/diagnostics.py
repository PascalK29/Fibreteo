from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.schemas.diagnostic import DiagnosticResultOut, DiagnosticRunRequest
from app.services.diagnostic_service import run_diagnostic

router = APIRouter(prefix="/diagnostics", tags=["Diagnostic FibreSense"])


@router.post("/run", response_model=DiagnosticResultOut)
def execute_fibresense(
    payload: DiagnosticRunRequest,
    db: Session = Depends(get_db),
) -> DiagnosticResultOut:
    try:
        return run_diagnostic(db, payload)
    except ValueError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc
