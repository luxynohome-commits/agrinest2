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
