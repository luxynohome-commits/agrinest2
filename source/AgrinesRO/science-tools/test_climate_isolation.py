"""Prove that the climate-only service cannot import or execute nutrition."""
import sys
from fastapi.testclient import TestClient
from climate_api import app

client = TestClient(app)
assert client.get("/climate").status_code == 200
assert client.get("/v1/health").json()["service"] == "climate"
assert client.get("/v1/readiness").json()["backends"] == {"climate_physics":"executed"}
r = client.post("/v1/climate/physics", json={"air_temp_c":25.0,"rh_percent":70.0,"leaf_temp_c":23.0})
assert r.status_code == 200 and abs(r.json()["result"]["air_vpd_kpa"]-0.9503333152520543)<1e-9
for path in ("/v1/farm/review","/v1/nutrition/review","/api/v1/nutrition/formula-options"):
    assert client.post(path,json={}).status_code == 404
assert not any(k in sys.modules for k in ("native_bridge","npk_review","scientific_api","farm_brain"))
assert "farm-run" not in client.get("/climate").text
print("Independent climate isolation passed")
