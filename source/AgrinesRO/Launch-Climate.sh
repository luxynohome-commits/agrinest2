#!/usr/bin/env bash
# Independent interactive climate API, not a four-engine installer.
set -euo pipefail
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/science-tools"
port="${CLIMATE_PORT:-8000}"
host=127.0.0.1
if [[ -n "${CODESPACE_NAME:-}" ]]; then host=0.0.0.0; fi
runtime="${HOME}/.cache/agrinest2-climate"
umask 077
mkdir -p "$runtime"
export AGRINEST_CLIMATE_DB_PATH="${AGRINEST_CLIMATE_DB_PATH:-$runtime/climate.sqlite3}"
if [[ ! -x "$runtime/venv/bin/python" ]]; then python3 -m venv "$runtime/venv"; fi
py="$runtime/venv/bin/python"
"$py" -m pip install 'fastapi>=0.115,<1' 'pydantic>=2.5,<3' 'uvicorn>=0.30,<1' 'httpx>=0.27,<1'
"$py" - <<'PY'
from fastapi.testclient import TestClient
from climate_api import app
from math import isclose
c = TestClient(app)
assert c.get("/v1/readiness").status_code == 200
assert c.get("/climate").status_code == 200
r = c.post("/api/v1/climate/manual-reading", json={"timestamp":"2026-01-01T12:00:00+00:00","zone_id":"launch-test","air_temp_c":25,"rh_percent":50,"leaf_temp_c":23})
assert r.status_code == 200, r.text
out = r.json()
assert isclose(out["physics"]["leaf_vpd_kpa"], 1.2255487636436455, abs_tol=.02)
assert out["vpd_chart"]["metric"] == "leaf_vpd_kpa"
assert out["automatic_actuator_commands"] == []
print("Manual climate preflight passed. External engines not certified by this check.")
PY
if [[ "${1:-}" == "--check" ]]; then exit 0; fi
if [[ -n "${CODESPACE_NAME:-}" ]]; then
  printf '\nKeep port %s PRIVATE in Codespaces Ports. Open:\nhttps://%s-%s.%s/climate\n' "$port" "$CODESPACE_NAME" "$port" "${GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN:-app.github.dev}"
else
  printf '\nOpen http://127.0.0.1:%s/climate\n' "$port"
fi
printf 'Keep this terminal running. Manual analysis only until external runtimes are separately verified.\n'
exec "$py" -m uvicorn climate_api:app --host "$host" --port "$port"
