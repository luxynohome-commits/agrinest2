"""Coordinate all real climate engines without conflating observed and modeled climates."""
from datetime import datetime
from math import isfinite
from .climate_monitor import climate_reading, analyze_climate_timeseries
from climate_forecast_bridge import forecast_sensor

def _time(value):
    return datetime.fromisoformat(value.replace("Z","+00:00"))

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
    return {"status":"all_four_engines_executed_research_review",
        "observed_sensor":selected,"forecasts":forecasts,
        "simulations":{"GreenLight-Gym2":gym,"GreenLightPlus":plus},
        "coupling":{"chronos_to_vpd":True,"common_sensor_history":True,
            "gym_plus_same_weather_verified":shared_weather,"direct_dynamic_coupling":False,
            "scope":"shared outdoor weather only; different model parameters and controls, not a calibrated coupled trajectory" if shared_weather else "parallel research scenarios, not a single calibrated greenhouse trajectory"},
        "field_use_approved":False,"automatic_actuator_commands":[]}
