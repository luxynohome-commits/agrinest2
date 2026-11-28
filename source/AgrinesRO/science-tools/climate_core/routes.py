from pathlib import Path
import os
from fastapi import APIRouter, HTTPException
from fastapi.responses import HTMLResponse
from pydantic import BaseModel
from .climate_monitor import analyze_climate_timeseries, climate_capabilities
from .climate_store import ClimateStore
from .climate_import import import_climate_csv
from .manual_entry import ManualClimateReading, analyze_manual
from .manual_journal import ManualJournal
import sqlite3
research_router = APIRouter()

@research_router.post("/api/v1/climate/manual-reading")
def climate_manual_reading(payload: ManualClimateReading):
    return analyze_manual(payload)

def manual_journal():
    path = os.getenv("AGRINEST_CLIMATE_DB_PATH", "")
    if not path:
        raise HTTPException(503, "Local climate storage disabled; configure AGRINEST_CLIMATE_DB_PATH")
    return ManualJournal(path)

@research_router.post("/api/v1/climate/manual-readings")
def climate_save_manual(payload: ManualClimateReading):
    result = analyze_manual(payload)
    try:
        receipt = manual_journal().save(payload)
    except ValueError as exc:
        raise HTTPException(409, str(exc)) from exc
    except (OSError, sqlite3.Error):
        raise HTTPException(503, "Climate journal unavailable") from None
    return {**result, **receipt}

@research_router.get("/api/v1/climate/manual-readings")
def climate_load_manual(zone_id: str, start: str, end: str, station_id: str | None = None, limit: int = 1000):
    try:
        return manual_journal().load(zone_id, station_id, start, end, limit)
    except ValueError as exc:
        raise HTTPException(422, str(exc)) from exc
    except (OSError, sqlite3.Error):
        raise HTTPException(503, "Climate journal unavailable") from None

class Payload(BaseModel):
    model_config={"extra":"forbid"}
    data:dict
@research_router.get("/climate",response_class=HTMLResponse)
def climate_dashboard():
    return (Path(__file__).resolve().parent/"webui"/"climate.html").read_text(encoding="utf-8")
@research_router.get("/api/v1/climate/capabilities")
def climate_coverage():
    return climate_capabilities()

@research_router.post("/api/v1/climate/analyze")
def climate_analyze(payload: Payload):
    try:
        return analyze_climate_timeseries(payload.data)
    except (ValueError, KeyError, TypeError, ArithmeticError) as exc:
        raise HTTPException(422, str(exc)) from exc

@research_router.post("/api/v1/climate/import-csv")
def climate_csv_import(payload: Payload):
    try:
        return import_climate_csv(**payload.data)
    except (ValueError, TypeError, KeyError) as exc:
        raise HTTPException(422, str(exc)) from exc

@research_router.post("/api/v1/climate/observations")
def climate_save_observations(payload: Payload):
    db=os.getenv("AGRINEST_CLIMATE_DB_PATH", "")
    if not db:
        raise HTTPException(503, "Local climate storage disabled; configure AGRINEST_CLIMATE_DB_PATH")
    try:
        if not isinstance(payload.data, dict) or set(payload.data) != {"observations"}:
            raise ValueError("Expected observations list only")
        return ClimateStore(db).append(payload.data["observations"])
    except (ValueError, TypeError) as exc:
        raise HTTPException(422, str(exc)) from exc

@research_router.get("/api/v1/climate/observations")
def climate_load_observations(zone_id: str, sensor_id: str, start: str, end: str, limit: int = 1000):
    db=os.getenv("AGRINEST_CLIMATE_DB_PATH", "")
    if not db:
        raise HTTPException(503, "Local climate storage disabled; configure AGRINEST_CLIMATE_DB_PATH")
    try:
        return {"observations": ClimateStore(db).get(zone_id=zone_id, sensor_id=sensor_id,
                               start=start, end=end, limit=limit), "source": "local_sqlite"}
    except (ValueError, TypeError) as exc:
        raise HTTPException(422, str(exc)) from exc


@research_router.get("/api/v1/climate/engines")
def climate_engines():
    from chronos_runner import interpreter as chronos, legacy_directory
    from fetch_chronos_weights import ROOT as weights
    from greenlight_runner import interpreter as gym
    from greenlightplus_runner import interpreter as plus
    epw = os.getenv("AGRINESRO_CLIMATE_EPW", "")
    def state(ready):
        return "files_present_execution_not_verified" if ready else "missing_runtime_or_inputs"
    return {"Chronos-2": state(chronos().is_file() and (weights/"model.safetensors").is_file()),
            "Chronos-T5": state(chronos().is_file() and (legacy_directory()/"model.safetensors").is_file()),
            "GreenLight-Gym2": state(gym().is_file()),
            "GreenLightPlus": state(plus().is_file() and bool(epw) and Path(epw).is_file()),
            "field_use_approved": False}

@research_router.post("/api/v1/climate/simulate/{engine}")
def climate_simulate(engine: str, payload: Payload):
    return _simulate(engine, payload.data)


def _simulate(engine, scenario, *, shared_forcing=None, export_forcing=False):
    import json
    import subprocess
    import tempfile
    from greenlight_runner import run_external as gym
    from greenlightplus_runner import run_external as plus
    data = dict(scenario)
    if engine not in ("GreenLight-Gym2", "GreenLightPlus"):
        raise HTTPException(422, "Unsupported simulation engine")
    if data.get("crop") != "tomato":
        raise HTTPException(422, "Upstream tomato research model only")
    if engine == "GreenLight-Gym2":
        if set(data) != {"crop", "actions"}:
            raise HTTPException(422, "Explicit tomato crop and control vectors required; no client file paths")
        actions = data["actions"]
        import math
        if not isinstance(actions, list) or not 1 <= len(actions) <= 2880 or any(
            not isinstance(a, list) or len(a) != 6 or any(
                type(v) not in (int, float) or not math.isfinite(v) or not -1 <= v <= 1 for v in a)
            for a in actions):
            raise HTTPException(422, "Expected 1..2880 six-value normalized research action vectors")
        if shared_forcing is not None:
            data["shared_forcing"] = shared_forcing
        runner, expected = gym, "GreenLight-Gym2 0.3.2"
    else:
        if set(data) != {"crop", "first_day", "days", "mature", "parameters"}:
            raise HTTPException(422, "Explicit scenario parameters required; no client file paths")
        epw = os.getenv("AGRINESRO_CLIMATE_EPW", "")
        if not epw or not Path(epw).is_file():
            raise HTTPException(503, "Server EPW weather file not configured")
        data["epw_path"] = epw
        if export_forcing:
            data["export_forcing"] = True
        runner, expected = plus, "GreenLightPlus 2.5"
    try:
        with tempfile.TemporaryDirectory(prefix="agrinesro-simulation-") as tmp:
            request = Path(tmp)/"scenario.json"
            request.write_text(json.dumps(data, allow_nan=False), encoding="utf-8")
            result = runner(request)
        if result.get("backend") != expected or result.get("field_use_approved") is not False or result.get("automatic_actuator_control") is not False:
            raise RuntimeError("Unexpected simulation result")
        return result
    except (ValueError, KeyError, TypeError, ArithmeticError):
        raise HTTPException(422, "Invalid simulation scenario") from None
    except (OSError, RuntimeError, subprocess.SubprocessError):
        raise HTTPException(503, "Verified simulation runtime or weather unavailable") from None


@research_router.post("/api/v1/climate/unified")
def climate_unified(payload: Payload):
    import subprocess
    from .unified import unified_climate
    if set(payload.data) - {"shared_weather"} != {"climate","zone_id","sensor_id","prediction_length","gym_scenario","plus_scenario"}:
        raise HTTPException(422,"Explicit sensor history and both research scenarios required")
    try:
        return unified_climate(**payload.data,
            simulate=_simulate)
    except (ValueError, KeyError, TypeError, ArithmeticError):
        raise HTTPException(422,"Invalid unified climate scenario") from None
    except (OSError, RuntimeError, subprocess.SubprocessError):
        raise HTTPException(503,"Required verified climate engine unavailable") from None
