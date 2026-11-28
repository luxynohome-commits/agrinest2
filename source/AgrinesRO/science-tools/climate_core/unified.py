"""Coordinate all real climate engines without conflating observed and modeled climates."""
from datetime import datetime
from math import isfinite
from .climate_monitor import climate_reading, analyze_climate_timeseries
from climate_forecast_bridge import forecast_sensor

def _time(value):
    return datetime.fromisoformat(value.replace("Z","+00:00"))

def simulation_forecast_exchange(gym, plus, prediction_length):
    """Use actual Gym outputs, not invented sensor rows, to score both real forecasts.
    The Plus EPW-derived forcing already drove this Gym run. No feedback into
    either physical model, no measured-site equivalence or actuator command.
    """
    import hashlib
    import json
    import tempfile
    from pathlib import Path
    from datetime import timedelta, timezone
    from chronos_runner import run_external

    steps = gym["steps"]
    if len(steps) != 96 or gym["completed_steps"] != 96:
        raise RuntimeError("Incomplete shared weather simulation")
    proof = gym["shared_weather"]
    if proof["epw_sha256"] != plus["weather_sha256"]:
        raise RuntimeError("Cross-engine weather identity mismatch")
    origin = datetime(2001, 1, 1, tzinfo=timezone.utc) + timedelta(days=proof["first_day"] - 1)
    rows = []
    for i, step in enumerate(steps, 1):
        if step["elapsed_seconds"] != i * 900:
            raise RuntimeError("Noncontiguous simulation time axis")
        co2, air, rh, pipe = step["observations"]["IndoorClimateObservations"]
        if not all(isfinite(v) for v in (co2, air, rh, pipe)) or not (-40 <= air <= 70 and 0 <= rh <= 100):
            raise ArithmeticError("Unphysical Gym output; no imputation")
        rows.append({"timestamp": (origin + timedelta(seconds=i*900)).isoformat(),
                     "air_temp_c": air, "rh_percent": rh})
    prefix, future = rows[:-prediction_length], rows[-prediction_length:]
    result = {}
    with tempfile.TemporaryDirectory(prefix="agrinesro-model-exchange-") as work:
        path = Path(work) / "history.json"
        for backend in ("Chronos-2", "Chronos-T5"):
            forecasts = {}
            for series, unit, field in (("temperature", "degC", "air_temp_c"),
                                        ("relative_humidity", "percent", "rh_percent")):
                request = {"backend": backend, "series": series, "unit": unit,
                           "prediction_length": prediction_length,
                           "history": [{"timestamp": r["timestamp"], "value": r[field]} for r in prefix]}
                payload = json.dumps(request, allow_nan=False, sort_keys=True).encode("utf-8")
                path.write_bytes(payload)
                forecast = run_external(path)
                if (forecast["backend"] != backend or forecast["series"] != series or
                        forecast["unit"] != unit or forecast["interval_seconds"] != 900 or
                        forecast["field_use_approved"] is not False or
                        len(forecast["predictions"]) != prediction_length):
                    raise RuntimeError("Simulation forecast contract mismatch")
                errors = []
                for pred, actual in zip(forecast["predictions"], future, strict=True):
                    if _time(pred["timestamp_utc"]) != _time(actual["timestamp"]):
                        raise RuntimeError("Simulation forecast holdout timestamp mismatch")
                    if not all(isfinite(pred[q]) for q in ("p10", "p50", "p90")) or not pred["p10"] <= pred["p50"] <= pred["p90"]:
                        raise ArithmeticError("Invalid forecast quantiles")
                    errors.append(abs(pred["p50"] - actual[field]))
                forecasts[series] = {"forecast": forecast, "request_sha256": hashlib.sha256(payload).hexdigest(),
                                     "mean_absolute_error": sum(errors) / prediction_length}
            derived = []
            for a, b, actual in zip(forecasts["temperature"]["forecast"]["predictions"],
                                    forecasts["relative_humidity"]["forecast"]["predictions"], future, strict=True):
                if _time(a["timestamp_utc"]) != _time(b["timestamp_utc"]):
                    raise RuntimeError("Simulation forecast times differ")
                air, rh = a["p50"], b["p50"]
                valid = -40 <= air <= 70 and 0 <= rh <= 100
                modeled = climate_reading(air, rh) if valid else None
                reference = climate_reading(actual["air_temp_c"], actual["rh_percent"])
                derived.append({"timestamp_utc": a["timestamp_utc"], "predicted_air_vpd_kpa": modeled["air_vpd_kpa"] if modeled else None,
                                "simulated_holdout_air_vpd_kpa": reference["air_vpd_kpa"],
                                "status": "separate_medians_not_joint_probability" if valid else "outside_physics_domain"})
            result[backend] = {"series": forecasts, "derived_physics": derived}
    return {"status": "real_simulation_to_both_forecasts_executed",
            "source": gym["backend"], "upstream_weather_source": plus["backend"],
            "weather_sha256": proof["epw_sha256"], "forcing_sha256": proof["forcing_sha256"],
            "time_basis": "synthetic UTC model clock, not a site measurement timestamp",
            "training_count": len(prefix), "holdout_count": len(future), "history": rows,
            "forecasts": result, "field_use_approved": False, "direct_dynamic_coupling": False}


def unified_climate(*, climate, zone_id, sensor_id, prediction_length, gym_scenario, plus_scenario, simulate, shared_weather=False):
    if type(shared_weather) is not bool:
        raise ValueError("Explicit boolean shared weather flag required")
    if type(prediction_length) is not int or not 1 <= prediction_length <= 24:
        raise ValueError("Unified forecast horizon must be 1..24 intervals")
    if not isinstance(gym_scenario,dict) or not isinstance(plus_scenario,dict):
        raise ValueError("Explicit independent simulation scenarios required")
    if gym_scenario.get("crop") != "tomato" or plus_scenario.get("crop") != "tomato":
        raise ValueError("Both upstream simulations currently support research tomato only")
    if not isinstance(gym_scenario.get("actions"),list) or not 1 <= len(gym_scenario["actions"]) <= 96:
        raise ValueError("Unified scenario supports 1..96 research control vectors")
    if shared_weather and (len(gym_scenario["actions"])!=96 or plus_scenario.get("days")!=1):
        raise ValueError("Shared weather requires one day and 96 Gym control intervals")
    if climate.get("crop") not in (None,"tomato"):
        raise ValueError("Do not mix another crop into a tomato research scenario")
    observed=analyze_climate_timeseries(climate)
    selected=next((s for s in observed["streams"] if (s["zone_id"],s["sensor_id"])==(zone_id,sensor_id)),None)
    if selected is None:
        raise ValueError("Requested sensor not found")
    forecasts={}
    for backend in ("Chronos-2","Chronos-T5"):
        results={}
        for series in ("temperature","relative_humidity"):
            results[series]=forecast_sensor(climate=climate,zone_id=zone_id,sensor_id=sensor_id,
                series=series,prediction_length=prediction_length,backend=backend)["forecast"]
        t=results["temperature"]
        rh=results["relative_humidity"]
        if t["interval_seconds"]!=rh["interval_seconds"] or t["unit"]!="degC" or rh["unit"]!="percent":
            raise RuntimeError("Forecast unit or interval mismatch")
        rows=[]
        for a,b in zip(t["predictions"],rh["predictions"],strict=True):
            if _time(a["timestamp_utc"])!=_time(b["timestamp_utc"]):
                raise RuntimeError("Forecast timestamps differ")
            air,humidity=a["p50"],b["p50"]
            if not isfinite(air) or not isfinite(humidity):
                raise ArithmeticError("Nonfinite median")
            valid=-40<=air<=70 and 0<=humidity<=100
            physics=climate_reading(air,humidity) if valid else None
            rows.append({"timestamp_utc":a["timestamp_utc"],"air_temp_c":air,"rh_percent":humidity,
                "air_vpd_kpa":physics["air_vpd_kpa"] if physics else None,
                "dewpoint_c":physics["dewpoint_c"] if physics else None,
                "leaf_vpd_kpa":None,"status":"separate_medians_not_joint_probability" if valid else "outside_physics_domain"})
        forecasts[backend]={"temperature":t,"relative_humidity":rh,"derived_physics":rows}
    # Both use the existing simulation routes and their explicit safety/validation checks.
    if shared_weather:
        import hashlib
        import json
        plus=simulate("GreenLightPlus",plus_scenario,export_forcing=True)
        forcing=plus.pop("shared_forcing")
        gym=simulate("GreenLight-Gym2",gym_scenario,shared_forcing=forcing)
        expected=hashlib.sha256(json.dumps(forcing["rows"],separators=(",",":"),allow_nan=False).encode()).hexdigest()
        proof=gym["shared_weather"]
        if (proof["forcing_sha256"]!=expected or proof["epw_sha256"]!=plus["weather_sha256"]
                or proof["converted_csv_sha256"]!=forcing["converted_csv_sha256"]
                or proof["first_day"]!=plus_scenario["first_day"] or gym["completed_steps"]!=96):
            raise RuntimeError("Shared weather exchange evidence mismatch")
        plus["shared_weather_provenance"]={k:v for k,v in forcing.items() if k!="rows"}
    else:
        gym=simulate("GreenLight-Gym2",gym_scenario)
        plus=simulate("GreenLightPlus",plus_scenario)
    exchange = simulation_forecast_exchange(gym, plus, prediction_length) if shared_weather else None
    return {"status":"all_four_engines_executed_research_review",
        "simulation_forecast_exchange":exchange,
        "observed_sensor":selected,"forecasts":forecasts,
        "simulations":{"GreenLight-Gym2":gym,"GreenLightPlus":plus},
        "coupling":{"chronos_to_vpd":True,"common_sensor_history":True,
            "gym_plus_same_weather_verified":shared_weather,"simulation_to_both_chronos":exchange is not None,"direct_dynamic_coupling":False,
            "scope":"shared outdoor weather -> Gym simulation -> both Chronos -> VPD holdout; no physical feedback or calibrated coupled trajectory" if shared_weather else "parallel research scenarios, not a single calibrated greenhouse trajectory"},
        "field_use_approved":False,"automatic_actuator_commands":[]}
