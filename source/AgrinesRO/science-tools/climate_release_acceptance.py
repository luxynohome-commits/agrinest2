"""Install the verified release inputs in the existing climate runtimes and test real inference.
CI engineering evidence only; no farm calibration or automatic actuator control.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import venv
from zipfile import ZipFile

from fetch_chronos_weights import ROOT as CHRONOS2, verify, digest
import chronos_runner
import greenlight_runner
import greenlightplus_runner

ROOT = Path(__file__).resolve().parent
ASSET_SHA = "4cd5b11795ed47dbafcd7725868d83feaa1a2b6d23d7014591dd2d6fa343f497"
ASSET_BYTES = 687167833
EPW = "Weather/IRN_Tehran-Mehrabad.407540_ITMY.epw"
GYM = "GreenLight/gl_gym-0.3.2-py3-none-any.whl"
PLUS = "GreenLight/GreenLightPlus-2.5-py3-none-any.whl"
MODELS = {
    "chronos-2": ["config.json", "model.safetensors", "README.md"],
    "chronos-t5-small": ["config.json", "model.safetensors", "README.md", "generation_config.json"],
}

def run(*args):
    subprocess.run([str(a) for a in args], check=True)

def unpack(archive, stage):
    if archive.stat().st_size != ASSET_BYTES or digest(archive) != ASSET_SHA:
        raise ValueError("Release size or SHA256 mismatch")
    wanted = [EPW, GYM, PLUS, "GreenLight/gl_gym-0.3.2.tar.gz", "EXPECTED_SHA256.txt"]
    wanted += [f"{model}/{name}" for model, files in MODELS.items() for name in files]
    stage.mkdir(parents=True, exist_ok=False)
    with ZipFile(archive) as z:
        for name in wanted:
            entries = [i for i in z.infolist() if i.filename == name]
            if len(entries) != 1 or entries[0].file_size > ASSET_BYTES:
                raise ValueError("Missing, duplicate or oversized release entry: " + name)
            dest = stage / name
            dest.parent.mkdir(parents=True, exist_ok=True)
            with z.open(entries[0]) as source, dest.open("xb") as target:
                shutil.copyfileobj(source, target, 1024 * 1024)
    verify(stage / "chronos-2")
    chronos_runner.verify_legacy(stage / "chronos-t5-small")
    if digest(stage / PLUS) != greenlightplus_runner.WHEEL_SHA:
        raise ValueError("GreenLightPlus official wheel hash mismatch")
    # The archive hash pins all files, including both Gym distributions and EPW.
    # Verify the supplied five-entry manifest as an additional check.
    expected = {}
    for line in (stage / "EXPECTED_SHA256.txt").read_text(encoding="utf-8-sig").splitlines():
        if not line.strip():
            continue
        checksum, name = line.split(maxsplit=1)
        name = name.strip().lstrip("*").removeprefix("./")
        if name not in wanted or name in expected or len(checksum) != 64:
            raise ValueError("Unexpected manifest entry: " + name)
        expected[name] = checksum.lower()
    required = {"chronos-2/model.safetensors", "chronos-t5-small/model.safetensors",
                GYM, PLUS, "GreenLight/gl_gym-0.3.2.tar.gz"}
    if set(expected) != required:
        raise ValueError("Incomplete release manifest")
    for name, checksum in expected.items():
        if digest(stage / name) != checksum:
            raise ValueError("Release manifest mismatch: " + name)
    with (stage / EPW).open(encoding="utf-8-sig", errors="replace") as file:
        header = file.readline().upper()
        if not header.startswith("LOCATION,") or "TEHRAN" not in header:
            raise ValueError("Unexpected EPW location")
    print("Release integrity, five manifest checks and Tehran EPW header passed", flush=True)

def install_env(env, interpreter, *packages):
    venv.EnvBuilder(with_pip=True).create(env)
    run(interpreter, "-m", "pip", "install", *packages)
    run(interpreter, "-m", "pip", "check")

def api_test(engine, stage):
    from fastapi.testclient import TestClient
    from climate_api import app
    with TestClient(app) as client:
        if engine == "chronos":
            from datetime import datetime, timedelta, timezone
            start = datetime(2024, 1, 1, tzinfo=timezone.utc)
            stamps = [(start + timedelta(minutes=15*i)).isoformat() for i in range(24)]
            climate = {"evaluated_at": stamps[-1], "max_gap_minutes": 15.0,
                       "sensor_provenance": {"test-zone/test-sensor": {
                           "calibrated_at": (start-timedelta(days=1)).isoformat(),
                           "calibration_reference": "synthetic software fixture, not farm calibration"}},
                       "observations": [{"timestamp": t, "zone_id": "test-zone", "sensor_id": "test-sensor",
                                         "air_temp_c": 22.0 + (i % 6)*0.5, "rh_percent": 70.0}
                                        for i,t in enumerate(stamps)]}
            for backend in ("Chronos-2", "Chronos-T5"):
                payload = {"climate": climate, "zone_id": "test-zone", "sensor_id": "test-sensor",
                           "series": "temperature", "prediction_length": 2, "backend": backend}
                response = client.post("/v1/climate/forecast", json=payload)
                assert response.status_code == 200, (backend, response.status_code, response.text)
                result = response.json()
                assert result["forecast"]["backend"] == backend
                assert len(result["forecast"]["predictions"]) == 2
                assert result["field_use_approved"] is False
                response = client.post("/v1/climate/forecast/holdout", json=payload)
                assert response.status_code == 200, (backend, response.status_code, response.text)
                result = response.json()
                assert result["holdout_count"] == 2 and result["field_use_approved"] is False
                print(backend + " real forecast and holdout through independent climate API passed", flush=True)
        else:
            if engine == "gym":
                name = "GreenLight-Gym2"
                payload = {"crop": "tomato", "actions": [[0.0]*6]*4}
            else:
                name = "GreenLightPlus"
                payload = json.loads((ROOT / "examples/greenlightplus-research-example.json").read_text())
                payload.pop("epw_path")
                os.environ["AGRINESRO_CLIMATE_EPW"] = str(stage / EPW)
            response = client.post("/api/v1/climate/simulate/" + name, json={"data": payload})
            assert response.status_code == 200, (name, response.status_code, response.text)
            result = response.json()
            assert result["backend"].startswith(name)
            assert result["field_use_approved"] is False and result["automatic_actuator_control"] is False
            if engine == "gym":
                assert result["completed_steps"] == 4
            else:
                assert result["days"] == 1 and result["weather_sha256"] == digest(stage / EPW)
            print(name + " real simulation through independent climate API passed", flush=True)
        print(json.dumps(result, allow_nan=False), flush=True)

def main():
    p = argparse.ArgumentParser()
    p.add_argument("archive", type=Path)
    p.add_argument("stage", type=Path)
    p.add_argument("engine", choices=["chronos", "gym", "plus"])
    a = p.parse_args()
    stage = a.stage.resolve()
    unpack(a.archive.resolve(), stage)
    if a.engine == "chronos":
        for name, dest in (("chronos-2", CHRONOS2), ("chronos-t5-small", chronos_runner.legacy_directory())):
            if not dest.exists():
                shutil.copytree(stage / name, dest)
        verify(CHRONOS2)
        chronos_runner.verify_legacy(chronos_runner.legacy_directory())
        # Use the upstream source already inspected and vendored in this repository.
        install_env(chronos_runner.ENV, chronos_runner.interpreter(),
                    ROOT / "vendor/chronos-forecasting", "transformers==4.57.1")
    elif a.engine == "gym":
        # The released PyPI wheel is pinned by the verified release and manifest.
        install_env(greenlight_runner.ENV, greenlight_runner.interpreter(), stage / GYM)
    else:
        greenlightplus_runner.install(stage / PLUS)
    api_test(a.engine, stage)

if __name__ == "__main__":
    main()
