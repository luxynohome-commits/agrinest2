"""Independent climate API: no fertilizer calculation or nutrition backend imports."""
from datetime import datetime, timezone
from math import isclose
import subprocess
from typing import Literal
from uuid import uuid4
from fastapi import APIRouter, FastAPI, HTTPException, Request, Response
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from pydantic import BaseModel, ConfigDict, Field
from climate_core.climate_monitor import climate_reading
from climate_core.routes import research_router

climate_router = APIRouter()

class RequestBase(BaseModel):
    model_config = ConfigDict(extra="forbid", strict=True, allow_inf_nan=False)

def response_trace():
    return {"contract_version": "1.2", "trace_id": str(uuid4()),
            "evaluated_at": datetime.now(timezone.utc).isoformat()}

class ClimateRequest(RequestBase):
    air_temp_c: float = Field(ge=-40, le=70)
    rh_percent: float = Field(ge=0, le=100)
    leaf_temp_c: float | None = Field(default=None, ge=-40, le=70)

class SensorObservation(RequestBase):
    timestamp: str = Field(min_length=1, max_length=50)
    zone_id: str = Field(min_length=1, max_length=80)
    sensor_id: str = Field(min_length=1, max_length=80)
    air_temp_c: float | None = Field(default=None, ge=-40, le=70)
    rh_percent: float | None = Field(default=None, ge=0, le=100)
    leaf_temp_c: float | None = Field(default=None, ge=-40, le=70)
    ppfd_umol_m2_s: float | None = Field(default=None, ge=0, le=10000)
    co2_ppm: float | None = Field(default=None, ge=0, le=10000)

class Calibration(RequestBase):
    calibrated_at: str = Field(min_length=1, max_length=50)
    calibration_reference: str = Field(min_length=8, max_length=500)

class SensorHistory(RequestBase):
    observations: list[SensorObservation] = Field(min_length=16, max_length=5000)
    evaluated_at: str = Field(min_length=1, max_length=50)
    sensor_provenance: dict[str, Calibration] = Field(max_length=100)
    max_gap_minutes: float = Field(default=30, ge=1, le=240)
    max_age_minutes: float = Field(default=30, ge=1, le=10080)

class ForecastRequest(RequestBase):
    climate: SensorHistory
    zone_id: str = Field(min_length=1, max_length=80)
    sensor_id: str = Field(min_length=1, max_length=80)
    series: Literal["temperature", "relative_humidity"]
    prediction_length: int = Field(ge=1, le=64)
    backend: Literal["Chronos-2", "Chronos-T5"] = "Chronos-2"

def _probe_climate_physics():
    result = climate_reading(air_temp_c=25, rh_percent=70, leaf_temp_c=23)
    return (isclose(result["air_vpd_kpa"], 0.950, abs_tol=0.002)
            and isclose(result["leaf_vpd_kpa"], 0.592, abs_tol=0.003))

@climate_router.post("/v1/climate/physics")
def climate(request: ClimateRequest):
    result = climate_reading(**request.model_dump())
    return {**response_trace(), "status": "computed_requires_review", "backend": "Science climate_monitor",
            "result": result, "field_use_approved": False, "automatic_actuator_commands": []}

@climate_router.post("/v1/climate/forecast")
def climate_forecast(request: ForecastRequest):
    from climate_forecast_bridge import forecast_sensor
    try:
        result = forecast_sensor(**request.model_dump(exclude_none=True))
    except (ValueError, TypeError, KeyError, ArithmeticError):
        raise HTTPException(status_code=422, detail="Invalid or insufficient sensor history") from None
    except (OSError, RuntimeError, subprocess.SubprocessError):
        raise HTTPException(status_code=503, detail="Verified requested Chronos inference unavailable") from None
    return {**result, **response_trace()}

@climate_router.post("/v1/climate/forecast/holdout")
def climate_holdout(request: ForecastRequest):
    from climate_forecast_bridge import evaluate_holdout
    try:
        result = evaluate_holdout(**request.model_dump(exclude_none=True))
    except (ValueError, TypeError, KeyError, ArithmeticError):
        raise HTTPException(422, detail="Invalid held-out sensor history") from None
    except (OSError, RuntimeError, subprocess.SubprocessError):
        raise HTTPException(503, detail="Verified Chronos inference unavailable") from None
    return {**result, **response_trace()}


app = FastAPI(title="AgrinesRO Independent Climate", version="0.2.0")
app.include_router(climate_router)
app.include_router(research_router)

@app.exception_handler(RequestValidationError)
async def validation_error(request: Request, exc: RequestValidationError):
    return JSONResponse(status_code=422, content={**response_trace(), "detail": [
        {k: e[k] for k in ("loc","msg","type")} for e in exc.errors()]})

@app.get("/v1/readiness")
def readiness(response: Response):
    ready = _probe_climate_physics()
    if not ready:
        response.status_code = 503
    return {**response_trace(), "status": "ready" if ready else "unavailable",
            "scope": "climate_physics", "backends": {"climate_physics": "executed" if ready else "unavailable"},
            "field_use_approved": False}


@app.get("/v1/health")
def health():
    return {"status": "service_running", "service": "climate",
            "external_backends_verified": False, "field_use_approved": False}
