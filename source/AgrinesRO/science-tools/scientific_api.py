"""Central API retained during nutrition-core replacement.

Run locally from science-tools: python -m uvicorn scientific_api:app --host 127.0.0.1
Do not expose publicly until authentication, authorization and deployment review.
"""
from datetime import datetime, timezone
from math import isclose
from hashlib import sha256
import json
import os
from pathlib import Path
import subprocess
import sys
from typing import Annotated, Literal
from uuid import uuid4
from fastapi import FastAPI, HTTPException, Query, Request, Response
from fastapi.exception_handlers import request_validation_exception_handler
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

ROOT = Path(__file__).resolve().parent


from climate_api import climate_router, _probe_climate_physics
app = FastAPI(title="AgrinesRO Scientific Core", version="0.2.0",
              description="Research review only; not field certified.")

class RequestBase(BaseModel):
    model_config = ConfigDict(extra="forbid", strict=True, allow_inf_nan=False)


Nonnegative = Annotated[float, Field(ge=0)]
Positive = Annotated[float, Field(gt=0)]
Fraction = Annotated[float, Field(ge=0, le=1)]
Identifier = Annotated[str, Field(min_length=1, max_length=80, pattern=r"^[\p{L}\p{N}_.-]+$")]
Reference = Annotated[str, Field(min_length=1, max_length=500, pattern=r"\S")]
Nutrient = Literal["NO3_N", "NH4_N", "P", "K", "Ca", "Mg", "S", "Na",
                   "Cl", "Fe", "Mn", "Zn", "Cu", "B", "Mo"]
ConcentrationUnit = Literal["mg/L", "ug/L", "mmol/L", "meq/L"]
CONTRACT_VERSION = "1.2"


def response_trace():
    return {
        "contract_version": CONTRACT_VERSION,
        "trace_id": str(uuid4()),
        "evaluated_at": datetime.now(timezone.utc).isoformat(),
    }


@app.exception_handler(RequestValidationError)
async def phase_one_validation_error(request: Request, exc: RequestValidationError):
    if request.url.path not in ("/v1/nutrition/review", "/v1/climate/physics",
                               "/v1/climate/forecast", "/v1/climate/forecast/holdout", "/v1/readiness",
                               "/v1/catalog/fertilizers", "/v1/catalog/formulas"):
        return await request_validation_exception_handler(request, exc)
    # Do not echo laboratory inputs. Excluding raw inputs also keeps NaN/Inf
    # from breaking JSON serialization of the validation error itself.
    details = [
        {key: error[key] for key in ("loc", "msg", "type")}
        for error in exc.errors()
    ]
    return JSONResponse(status_code=422, content={**response_trace(), "detail": details})

@app.get("/v1/health")
def health():
    # A successful HTTP response only verifies the process, not external engines.
    return {"status": "service_running", "external_backends_verified": False,
            "field_use_approved": False}
def _probe_nutrition():
    # A diagnostic calculation only. Never use probe inputs as a crop prescription.
    probe = {"formulation": {"volume_l": 1000, "targets": {"K": {"value_mg_l": 39.1},
             "NO3_N": {"value_mg_l": 14.0}}, "fertilizers": [{"id": "Potassium Nitrate"}],
             "water_mix": {"sources": [{"id": "probe", "fraction": 1}]}},
             "lab_sources": {"probe": {"human_confirmed": True, "lab_reference": "readiness diagnostic",
             "observations": [{"analyte": k, "value": 0, "unit": "mg/L"} for k in ("K", "NO3_N")]}}}
    dossier = solve(probe)["result"]["stages"]["nutrition_dossier"]
    elements = dossier["modeled_elements_mg_l"]
    return (dossier["fertilizer_masses_kg"]["Potassium Nitrate"] > 0
            and isclose(elements["K"], 39.1, abs_tol=0.5)
            and isclose(elements["NO3_N"], 14.0, abs_tol=0.5))


@app.get("/v1/readiness", responses={503: {"description": "Requested backend unavailable"}})
def readiness(response: Response, module: Literal["all", "nutrition_review", "climate_physics"] = "all"):
    backends = {}
    if module != "climate_physics":
        try:
            backends["hydrobuddy"] = "executed" if _probe_nutrition() else "unavailable"
        except (OSError, RuntimeError, ValueError, KeyError, subprocess.SubprocessError):
            backends["hydrobuddy"] = "unavailable"
    if module != "nutrition_review":
        backends["climate_physics"] = "executed" if _probe_climate_physics() else "unavailable"
    ready = all(value == "executed" for value in backends.values())
    if not ready:
        response.status_code = 503
    return {**response_trace(), "status": "ready" if ready else "unavailable", "scope": module, "backends": backends, "field_use_approved": False}

@app.post("/v1/nutrition/review")
def nutrition(request: dict):
    try:
        # The farmer prescription path has a single authoritative solver.
        return {**response_trace(), **solve(request)}
    except (ValueError, KeyError, TypeError) as exc:
        raise HTTPException(422, detail=str(exc)) from None
    except (OSError, RuntimeError, subprocess.SubprocessError) as exc:
        raise HTTPException(503, detail=str(exc)) from None

@app.get("/v1/catalog/{kind}")
def catalog(kind: Literal["fertilizers", "formulas"]):
    from native_bridge import native_catalog, reference_bank
    if kind == "fertilizers":
        return native_catalog()
    return reference_bank()

from native_bridge import router as native_router, solve, runtime
app.include_router(native_router)
from npk_review import router as npk_router
app.include_router(npk_router)
from climate_core.routes import research_router
app.include_router(research_router)
app.include_router(climate_router)
from dashboard import router as dashboard_router
app.include_router(dashboard_router)
nutrition_ui = ROOT / "nutrition-web-dist"
if (nutrition_ui / "index.html").is_file():
    app.mount("/nutrition", StaticFiles(directory=nutrition_ui, html=True), name="nutrition_ui")
