#!/usr/bin/env bash
# Run actual native HydroBuddy worker; never substitute another solver.
set -euo pipefail
umask 077
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
port="${NUTRITION_PORT:-8001}"
host=127.0.0.1
if [[ -n "${CODESPACE_NAME:-}" ]]; then host=0.0.0.0; fi
for cmd in python3 npm lazbuild xvfb-run xauth; do
  command -v "$cmd" >/dev/null || { echo "Missing prerequisite: $cmd" >&2; exit 1; }
done
if [[ -n "${CODESPACE_NAME:-}" ]]; then
  climate_url="https://${CODESPACE_NAME}-${CLIMATE_PORT:-8000}.${GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN:-app.github.dev}/climate"
else
  climate_url="http://127.0.0.1:${CLIMATE_PORT:-8000}/climate"
fi
export AGRINESRO_CLIMATE_URL="${AGRINESRO_CLIMATE_URL:-$climate_url}"
cache="${HOME}/.cache/agrinest2-nutrition"
mkdir -p "$cache"
if [[ ! -x "$cache/venv/bin/python" ]]; then python3 -m venv "$cache/venv"; fi
py="$cache/venv/bin/python"
"$py" -m pip install -r science-tools/requirements-api.in
version="$(git rev-parse HEAD)"
export AGRINESRO_NATIVE_RUNTIME="${AGRINESRO_NATIVE_RUNTIME:-$cache/native-$version}"
if [[ ! -x "$AGRINESRO_NATIVE_RUNTIME/agriness_nutrient_studio" ]]; then
  "$py" science-tools/build_native_worker.py --output "$AGRINESRO_NATIVE_RUNTIME"
fi
(cd nutrition-web && npm ci --ignore-scripts && npm run build)
cd science-tools
"$py" - <<'PY'
from fastapi.testclient import TestClient
from scientific_api import app
c=TestClient(app)
r=c.get("/v1/readiness?module=nutrition_review")
assert r.status_code==200, r.text
assert r.json()["backends"]["hydrobuddy"]=="executed"
assert c.get("/nutrition/").status_code==200
print("HydroBuddy readiness passed")
PY
if [[ "${1:-}" == "--check" ]]; then exit 0; fi
if [[ -n "${CODESPACE_NAME:-}" ]]; then
 printf 'Keep port %s PRIVATE. Open https://%s-%s.%s/nutrition/\n' "$port" "$CODESPACE_NAME" "$port" "${GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN:-app.github.dev}"
else
 printf 'Open http://127.0.0.1:%s/nutrition/\n' "$port"
fi
exec "$py" -m uvicorn scientific_api:app --host "$host" --port "$port"
