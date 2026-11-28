"""Climate regressions independent of nutrition and Windows packaging."""
import math
from studio_science import run_climate

# The canonical independent climate_monitor API returns one physical reading,
# not a dict of legacy engine results. Keep strict numerical checks.
reading = run_climate(25, 70, 23)
assert math.isclose(reading["air_vpd_kpa"], 0.9503333152520543, abs_tol=1e-10)
assert math.isclose(reading["leaf_vpd_kpa"], 0.591993220142276, abs_tol=1e-10)
assert reading["leaf_temp_measured"] is True
saturated = run_climate(25, 100, None)
assert math.isclose(saturated["air_vpd_kpa"], 0, abs_tol=1e-12)
assert saturated["leaf_vpd_kpa"] is None
try:
    run_climate(25, 101, None)
except ValueError:
    pass
else:
    raise AssertionError('Invalid relative humidity accepted')


# Standalone crop-growth model was removed by owner; retain physical climate regression.
print('Independent physical climate regression passed')

from fastapi.testclient import TestClient
from climate_api import app
c = TestClient(app)
path = "/api/v1/climate/manual-reading"
base = {"timestamp":"2026-11-28T12:00:00+03:30","zone_id":"A","air_temp_c":25,"rh_percent":70,"leaf_temp_c":23,"outside_temp_c":15,"outside_rh_percent":80,"illuminance_lux":20000}
r = c.post(path,json=base)
assert r.status_code == 200, r.text
out = r.json()
assert math.isclose(out["physics"]["air_vpd_kpa"],0.9503333152520543,abs_tol=1e-10)
assert out["inside_minus_outside_temp_c"] == 10
assert out["reading"]["ppfd_umol_m2_s"] is None
assert out["dli_mol_m2_day"] is None and out["forecast"] is None and out["stored"] is False
assert out["source"] == "manual_entry" and out["automatic_actuator_commands"] == []
for bad in ({"outside_rh_percent":101},{"rh_percent":-1},{"timestamp":"2026-11-28T12:00:00"},{"air_temp_c":"25"},{"heating_on":"true"},{"zone_id":" "}):
    assert c.post(path,json={**base,**bad}).status_code == 422,bad
page = c.get("/climate").text
assert all(x in page for x in ('manual-now','outside-temp','outside-rh','/api/v1/climate/manual-reading'))
print("Manual climate entry contract passed")

# User-supplied VPD reference case: 25 C air, 23 C leaf, 50% RH.
r = c.post(path,json={**base,"rh_percent":50})
assert r.status_code == 200, r.text
out = r.json()
chart = out["vpd_chart"]
assert math.isclose(chart["current"]["vpd_kpa"],out["physics"]["leaf_vpd_kpa"])
assert abs(chart["current"]["vpd_kpa"]-1.23)<0.02
assert chart["target_kpa"] is None and chart["conditional_target_rh"] is None
row = next(x for x in chart["rows"] if x["air_temp_c"]==25)
assert math.isclose(row["cells"][chart["rh_percent"].index(50)]["vpd_kpa"],chart["current"]["vpd_kpa"])
target = {"leaf_vpd_target_min_kpa":0.8,"leaf_vpd_target_max_kpa":1.2,"leaf_vpd_target_reference":"Test only: numerical bound check"}
r = c.post(path,json={**base,**target})
assert r.status_code == 200, r.text
bounds = r.json()["vpd_chart"]["conditional_target_rh"]
assert 0<=bounds["min_percent"]<bounds["max_percent"]<=100
assert c.post(path,json={**base,"leaf_temp_c":None,**target}).status_code==422
assert c.post(path,json={**base,"leaf_vpd_target_min_kpa":0.8}).status_code==422
assert c.post(path,json={**base,"leaf_temp_c":None}).json()["vpd_chart"]["metric"]=="air_vpd_kpa"
assert "vpd-matrix" in c.get("/climate").text
print("VPD chart reference and target validation passed")
