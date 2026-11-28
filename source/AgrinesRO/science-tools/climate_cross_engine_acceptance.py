"""Cross-engine engineering acceptance using actual model outputs, never measured farm data."""
from datetime import datetime, timedelta, timezone
import hashlib
import json
import math
import os
from pathlib import Path
import tempfile

from fastapi.testclient import TestClient
from climate_api import app
from chronos_runner import run_external
from climate_release_acceptance import EPW
from fetch_chronos_weights import digest

ROOT = Path(__file__).resolve().parent

def post(client, url, data):
    response = client.post(url, json=data)
    assert response.status_code == 200, (url, response.status_code, response.text)
    return response.json()

def browser_shared_review(payload, screenshot):
    """Run the actual user button against the local HTTP API and real engines."""
    import socket
    import threading
    import time
    import uvicorn
    from playwright.sync_api import sync_playwright, expect
    with socket.socket() as listener:
        listener.bind(("127.0.0.1",0))
        port=listener.getsockname()[1]
        server=uvicorn.Server(uvicorn.Config(app,host="127.0.0.1",port=port,log_config=None,access_log=False))
        thread=threading.Thread(target=server.run,kwargs={"sockets":[listener]},daemon=True)
        thread.start()
        try:
            deadline=time.monotonic()+30
            while not server.started:
                if not thread.is_alive() or time.monotonic()>deadline:
                    raise RuntimeError("Local climate server failed to start")
                time.sleep(.05)
            with sync_playwright() as pw:
                browser=pw.chromium.launch()
                page=browser.new_page(viewport={"width":1280,"height":900})
                page.goto(f"http://127.0.0.1:{port}/climate")
                assert page.request.post(f"http://127.0.0.1:{port}/v1/nutrition/review", data={}).status == 404
                page.locator("#air").fill("25")
                page.locator("#rh").fill("50")
                page.locator("#leaf").fill("23")
                with page.expect_response(lambda r: r.url.endswith("/api/v1/climate/manual-reading")) as manual:
                    page.locator("#manual-now").click()
                assert manual.value.status == 200, manual.value.text()
                expect(page.locator("#manual-output")).to_contain_text("VPD برگ: 1.23 kPa")
                language = page.locator("#climate-language")
                language.select_option("en")
                expect(page.locator("#manual-output")).to_contain_text("Leaf VPD: 1.23 kPa")
                expect(page.locator("#air")).to_have_value("25")
                language.select_option("fa")
                expect(page.locator("#manual-output")).to_contain_text("VPD برگ: 1.23 kPa")
                page.locator("#unified-input").fill(json.dumps(payload,allow_nan=False))
                with page.expect_response(lambda r:r.url.endswith("/api/v1/climate/unified"),timeout=1200000) as pending:
                    page.locator("#unified-run").click()
                response=pending.value
                assert response.status==200,response.text()
                expect(page.locator("#unified-status")).to_contain_text("نتیجه پژوهشی",timeout=30000)
                output=json.loads(page.locator("#unified-output").inner_text())
                assert output==response.json()
                page.screenshot(path=str(screenshot),full_page=True)
                browser.close()
                return output
        finally:
            server.should_exit=True
            thread.join(timeout=20)

def main(epw, destination):
    os.environ["AGRINESRO_CLIMATE_EPW"] = str(epw.resolve())
    assert "/v1/nutrition/review" not in app.openapi()["paths"]
    report = {"scope": "research software integration; simulated inputs only",
              "field_use_approved": False, "automatic_actuator_commands": [],
              "coupling": {"gym_to_chronos": True, "chronos_to_physics": True,
                           "greenlightplus_same_api": True,
                           "greenlightplus_direct_dynamic_coupling": False,
                           "common_weather_between_gym_and_plus": False}}
    with TestClient(app) as client, tempfile.TemporaryDirectory() as tmp:
        gym = post(client, "/api/v1/climate/simulate/GreenLight-Gym2",
                   {"data": {"crop":"tomato", "actions":[[0.0]*6]*24}})
        assert gym["backend"] == "GreenLight-Gym2 0.3.2"
        assert gym["completed_steps"] == 24 and gym["field_use_approved"] is False
        assert gym["automatic_actuator_control"] is False
        # Upstream IndoorClimateObservations.obs_names = co2_air, temp_air, rh_air, pipe_temp.
        # The UTC origin is a software test clock, not an observed local timestamp.
        origin = datetime(2024, 1, 1, tzinfo=timezone.utc)
        rows = []
        for i, step in enumerate(gym["steps"], 1):
            assert step["elapsed_seconds"] == 900*i
            co2, temp, rh, pipe = step["observations"]["IndoorClimateObservations"]
            assert all(math.isfinite(x) for x in (co2,temp,rh,pipe))
            assert -40 <= temp <= 70 and 0 <= rh <= 100, (i,temp,rh)
            rows.append({"timestamp": (origin+timedelta(seconds=step["elapsed_seconds"])).isoformat(),
                         "air_temp_c": temp, "rh_percent": rh})
        report["gym"] = {"backend":gym["backend"], "weather":gym["weather_source"],
                         "samples":rows, "time_origin":"synthetic test clock, not site timestamp"}
        report["forecasts"] = {}
        for backend in ("Chronos-2", "Chronos-T5"):
            series_results = {}
            for series, unit, field in (("temperature","degC","air_temp_c"),
                                         ("relative_humidity","percent","rh_percent")):
                payload = {"backend":backend,"series":series,"unit":unit,"prediction_length":2,
                           "history":[{"timestamp":r["timestamp"],"value":r[field]} for r in rows[:-2]]}
                path = Path(tmp)/"forecast.json"
                path.write_text(json.dumps(payload,allow_nan=False),encoding="utf-8")
                # Direct existing runtime interface avoids relabeling simulation as calibrated sensor data.
                forecast = run_external(path)
                assert forecast["backend"] == backend and forecast["unit"] == unit
                assert forecast["interval_seconds"] == 900 and forecast["field_use_approved"] is False
                assert len(forecast["predictions"]) == 2
                for prediction,actual in zip(forecast["predictions"],rows[-2:],strict=True):
                    assert datetime.fromisoformat(prediction["timestamp_utc"].replace("Z","+00:00")) == datetime.fromisoformat(actual["timestamp"])
                    assert all(math.isfinite(prediction[q]) for q in ("p10","p50","p90"))
                    assert prediction["p10"] <= prediction["p50"] <= prediction["p90"]
                series_results[series] = forecast
            vpd = []
            for t,rh,actual in zip(series_results["temperature"]["predictions"],
                                   series_results["relative_humidity"]["predictions"],rows[-2:],strict=True):
                assert t["timestamp_utc"] == rh["timestamp_utc"]
                observed = post(client,"/v1/climate/physics",{"air_temp_c":actual["air_temp_c"],"rh_percent":actual["rh_percent"]})["result"]
                # Never silently clamp out-of-range predictions or infer leaf temperature.
                if not (-40 <= t["p50"] <= 70 and 0 <= rh["p50"] <= 100):
                    vpd.append({"timestamp":t["timestamp_utc"],"status":"median_outside_physics_domain"})
                    continue
                predicted = post(client,"/v1/climate/physics",{"air_temp_c":t["p50"],"rh_percent":rh["p50"]})["result"]
                expected = 0.6108*math.exp(17.27*t["p50"]/(t["p50"]+237.3))*(1-rh["p50"]/100)
                assert math.isclose(predicted["air_vpd_kpa"],expected,rel_tol=1e-9,abs_tol=1e-9)
                assert predicted["leaf_vpd_kpa"] is None
                vpd.append({"timestamp":t["timestamp_utc"],"status":"computed_from_separate_medians_not_joint_quantile",
                            "predicted_air_vpd_kpa":predicted["air_vpd_kpa"],
                            "simulated_holdout_air_vpd_kpa":observed["air_vpd_kpa"]})
            assert any(x["status"].startswith("computed") for x in vpd), (backend,vpd)
            report["forecasts"][backend] = {"series":series_results,"vpd":vpd}
        plus_payload = json.loads((ROOT/"examples/greenlightplus-research-example.json").read_text())
        plus_payload.pop("epw_path")
        plus = post(client,"/api/v1/climate/simulate/GreenLightPlus",{"data":plus_payload})
        assert plus["backend"] == "GreenLightPlus 2.5" and plus["days"] == 1
        assert plus["weather_sha256"] == digest(epw)
        assert plus["field_use_approved"] is False and plus["automatic_actuator_control"] is False
        assert all(math.isfinite(v) and v>=0 for v in plus["results"].values())
        report["greenlightplus"] = plus
        # Separate synthetic sensor fixture: not farm measurements or real calibration.
        stamps=[(origin+timedelta(minutes=15*i)).isoformat() for i in range(24)]
        os.environ["AGRINEST_CLIMATE_DB_PATH"] = str(Path(tmp) / "acceptance.sqlite3")
        for i, stamp in enumerate(stamps):
            receipt = post(client, "/api/v1/climate/manual-readings", {
                "timestamp": stamp, "zone_id": "test-zone", "station_id": "test-sensor",
                "air_temp_c": 22.0 + (i % 6) * 0.5, "rh_percent": 70.0,
            })
            assert receipt["stored"] is True
        projected = client.get("/api/v1/climate/manual-series", params={
            "zone_id": "test-zone", "station_id": "test-sensor", "start": stamps[0],
            "end": (origin + timedelta(hours=6)).isoformat(), "evaluated_at": stamps[-1],
            "calibrated_at": (origin - timedelta(days=1)).isoformat(),
            "calibration_reference": "synthetic software fixture only", "max_gap_minutes": 15,
        })
        assert projected.status_code == 200, projected.text
        history = projected.json()["climate"]
        assert [row["timestamp"] for row in history["observations"]] == stamps
        assert client.post("/api/v1/climate/unified",json={"data":{}}).status_code==422
        combined=post(client,"/api/v1/climate/unified",{"data":{
            "climate":history,"zone_id":"test-zone","sensor_id":"test-sensor","prediction_length":2,
            "gym_scenario":{"crop":"tomato","actions":[[0.0]*6]*4},
            "plus_scenario":plus_payload}})
        assert combined["status"]=="all_four_engines_executed_research_review"
        assert set(combined["forecasts"])=={"Chronos-2","Chronos-T5"}
        assert set(combined["simulations"])=={"GreenLight-Gym2","GreenLightPlus"}
        assert combined["field_use_approved"] is False
        assert combined["coupling"]["direct_dynamic_coupling"] is False
        assert all(len(v["derived_physics"])==2 for v in combined["forecasts"].values())
        report["unified_api"]=combined
        shared_payload={
            "climate":history,"zone_id":"test-zone","sensor_id":"test-sensor","prediction_length":2,
            "gym_scenario":{"crop":"tomato","actions":[[0.0]*6]*96},
            "plus_scenario":plus_payload,"shared_weather":True}
        shared=(browser_shared_review(shared_payload,destination.with_suffix(".png")) if os.getenv("AGRINESRO_BROWSER_CLIMATE_ACCEPTANCE")=="1" else post(client,"/api/v1/climate/unified",{"data":shared_payload}))
        assert shared["coupling"]["gym_plus_same_weather_verified"] is True
        assert shared["coupling"]["direct_dynamic_coupling"] is False
        g=shared["simulations"]["GreenLight-Gym2"]
        p=shared["simulations"]["GreenLightPlus"]
        assert g["completed_steps"]==96 and g["shared_weather"]["step_seconds"]==900
        assert g["shared_weather"]["epw_sha256"]==p["weather_sha256"]==digest(epw)
        assert g["shared_weather"]["converted_csv_sha256"]==p["shared_weather_provenance"]["converted_csv_sha256"]
        assert all(row["elapsed_seconds"]==900*i for i,row in enumerate(g["steps"],1))
        assert shared["field_use_approved"] is False
        exchange = shared["simulation_forecast_exchange"]
        assert shared["coupling"]["simulation_to_both_chronos"] is True
        assert exchange["status"] == "real_simulation_to_both_forecasts_executed"
        assert exchange["weather_sha256"] == digest(epw)
        assert exchange["forcing_sha256"] == g["shared_weather"]["forcing_sha256"]
        assert exchange["training_count"] == 94 and exchange["holdout_count"] == 2
        assert len(exchange["history"]) == 96
        for row, step in zip(exchange["history"], g["steps"], strict=True):
            _, air, rh, _ = step["observations"]["IndoorClimateObservations"]
            assert row["air_temp_c"] == air and row["rh_percent"] == rh
        for backend in ("Chronos-2", "Chronos-T5"):
            entry = exchange["forecasts"][backend]
            for series, field in (("temperature", "air_temp_c"), ("relative_humidity", "rh_percent")):
                scored = entry["series"][series]
                prediction = scored["forecast"]
                assert prediction["backend"] == backend and prediction["interval_seconds"] == 900
                assert len(prediction["model_weights_sha256"]) == 64
                actual = exchange["history"][-2:]
                expected_mae = sum(abs(a[field] - p["p50"]) for a, p in zip(actual, prediction["predictions"], strict=True)) / 2
                assert math.isclose(scored["mean_absolute_error"], expected_mae, abs_tol=1e-10)
            for row in entry["derived_physics"]:
                assert row["simulated_holdout_air_vpd_kpa"] >= 0
        print("Integrated Plus weather -> Gym -> both real Chronos -> VPD holdout passed.")
        report["shared_weather_unified_api"]=shared
        report["coupling"]["common_weather_between_gym_and_plus"]=True

    destination.write_text(json.dumps(report,allow_nan=False,indent=2),encoding="utf-8")
    print("Real Gym -> both Chronos -> VPD exchange and independent Plus API acceptance passed.")
    print("Shared EPW forcing verified for one day; dynamic coupling and field equivalence remain unverified.")

if __name__ == "__main__":
    import argparse
    parser = argparse.ArgumentParser()
    parser.add_argument("epw",type=Path)
    parser.add_argument("report",type=Path)
    a=parser.parse_args()
    main(a.epw,a.report)
