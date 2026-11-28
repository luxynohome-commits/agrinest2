"""Real Chromium + local HTTP API + compiled worker; no mocked calculation.
The reference requests use the existing Yara/Resh fixtures, not UI form entry.
"""
import json
import math
import os
import subprocess
import sys
import time
import unittest
import urllib.request
from pathlib import Path
from unittest.mock import patch
from playwright.sync_api import sync_playwright
import test_yara_soil_pepper_21666 as fixtures

ROOT = Path(__file__).resolve().parent
from contextlib import ExitStack, contextmanager
import queue
import threading


@contextmanager
def desktop_url(script, env):
    server = subprocess.Popen([sys.executable, str(ROOT / script), "--no-browser"],
                              cwd=ROOT, env=env, stdout=subprocess.PIPE, text=True)
    try:
        lines = queue.Queue()
        threading.Thread(target=lambda: lines.put(server.stdout.readline().strip()), daemon=True).start()
        url = lines.get(timeout=60)
        assert url.startswith("http://127.0.0.1:"), url
        yield url
    finally:
        server.terminate()
        try:
            server.wait(timeout=15)
        except subprocess.TimeoutExpired:
            server.kill()
            server.wait()


with ExitStack() as services:
    climate_url = services.enter_context(desktop_url("climate_desktop.py", os.environ.copy()))
    url = services.enter_context(desktop_url("nutrition_desktop.py", {**os.environ, "AGRINESRO_CLIMATE_URL": climate_url}))
    assert url.endswith("/nutrition/") and climate_url.endswith("/climate")
    with sync_playwright() as pw:
        browser = pw.chromium.launch()
        page = browser.new_page(viewport={"width": 1280, "height": 900})
        page.goto(url, wait_until="domcontentloaded")
        page.locator('select[data-unit]').first.wait_for(timeout=30000)
        page.locator('select[name="system"]').select_option("soil_fertigation")
        assert page.locator('input[name^="soil-"]').count() == 0
        assert page.get_by_role("link", name="تفسیر مستقل آزمایش خاک").count() == 1
        assert page.locator('input[name="delivery-audit"]').count() == 0
        assert page.locator('input[name^="stock-measured-water"]').count() == 0
        page.locator('select[name="system"]').select_option("soilless_inert")
        units = page.locator('select[data-unit]').first.locator('option').all_text_contents()
        assert {"mg/L", "ppm", "µmol/L"}.issubset(units), units
        page.locator('select[data-unit]').first.select_option("ppm")
        assert page.locator('input[name="well-density"]').count() == 1
        page.locator('input[name="well-density"]').fill("1.02")
        page.locator('select[data-unit]').first.select_option("µmol/L")
        from playwright.sync_api import expect
        modes = page.get_by_role("combobox", name="مخازن", exact=True)
        expect(modes).to_have_count(1)
        for mode in ("0", "2", "8"):
            modes.select_option(mode)
            expect(modes).to_have_value(mode)
            expect(page.locator('input[name^="factor"]')).to_have_count(int(mode))
        for channel in ("D", "E", "F", "G", "H"):
            page.get_by_role("checkbox", name="مخزن " + channel, exact=True).uncheck()
        expect(page.locator('input[name^="factor"]')).to_have_count(3)
        for channel in ("D", "E", "F", "G", "H"):
            page.get_by_role("checkbox", name="مخزن " + channel, exact=True).check()
        expect(page.locator('input[name^="factor"]')).to_have_count(8)
        modes.select_option("0")
        page.locator('[name="growth-stage"]').select_option("vegetative")
        for name, value in {
            "batch": "acceptance-1", "zone": "test-zone", "volume": "1000",
            "well-ref": "engineering fixture", "well-report": "test-01",
            "well-temp": "20", "well-ph": "7", "source-reference": "engineering fixture",
            "target-K": "41.1", "target-NO3_N": "14",
        }.items():
            page.locator(f'input[name="{name}"]').fill(value)
        page.locator("[data-species]").select_option("K")
        page.locator("[data-unit]").select_option("mg/L")
        page.locator("[data-value]").fill("2")
        for name in ("well-confirmed", "accept-water-missing", "accept-target-missing"):
            page.locator(f'input[name="{name}"]').check()
        page.locator('input[name="fertilizer"][value="Potassium Nitrate"]').check()
        with page.expect_response(lambda r: r.url.endswith("/water-preview")) as preview:
            page.get_by_role("button", name="بررسی و نمایش آب ورودی HydroBuddy").click()
        assert preview.value.status == 200, preview.value.text()
        with page.expect_response(lambda r: r.url.endswith("/v1/nutrition/review")) as issued:
            page.get_by_role("button", name="محاسبه نسخه HydroBuddy").click()
        assert issued.value.status == 200, issued.value.text()
        result = issued.value.json()
        dossier = result["result"]["stages"]["nutrition_dossier"]
        assert dossier["water_input_evidence"] == preview.value.json()
        assert dossier["water_input_evidence"]["native_water_input_mg_l"]["K"] == 2
        assert dossier["fertilizer_masses_kg"]["Potassium Nitrate"] > 0
        assert math.isclose(dossier["modeled_elements_mg_l"]["K"], 41.1, abs_tol=.5)
        expect(page.locator(".result")).to_contain_text("Potassium Nitrate")
        with page.expect_download() as saved:
            page.get_by_role("button", name="دریافت پرونده JSON").click()
        assert json.loads(saved.value.path().read_text(encoding="utf-8")) == result
        print("Farmer form to native Pascal to downloaded dossier:", result["binary_sha256"],
              dossier["fertilizer_masses_kg"], dossier["modeled_elements_mg_l"]["K"], flush=True)
        page.screenshot(path=str(ROOT / "nutrition-browser.png"), full_page=True)
        def over_http(payload):
            result = page.evaluate("""async payload => {
                const r = await fetch('/v1/nutrition/review', {
                    method:'POST', headers:{'Content-Type':'application/json'},
                    body:JSON.stringify(payload)
                });
                return {status:r.status, body:await r.json()};
            }""", payload)
            assert result["status"] == 200, result
            return result["body"]
        with patch.object(fixtures, "nutrition", over_http):
            suite = unittest.TestSuite(fixtures.PepperWaterAcceptance(name) for name in (
                "test_sample_21666", "test_native_resh_lettuce",
                "test_phosphorus_and_sulfur_are_both_targets"))
            result = unittest.TextTestRunner(verbosity=2).run(suite)
            if not result.wasSuccessful():
                raise SystemExit(1)
        # Use the actual climate dashboard, not a mocked endpoint or JavaScript-only result.
        page.get_by_role("link",name="اقلیم هوشمند گلخانه").click()
        expect(page).to_have_url(climate_url)
        page.locator("#air").fill("25")
        page.locator("#rh").fill("70")
        page.locator("#add").click()
        with page.expect_response(lambda r: r.url.endswith("/api/v1/climate/analyze")) as response:
            page.locator("#run").click()
        assert response.value.status == 200, response.value.text()
        expect(page.locator("#vpd")).to_have_text("0.95")
        expect(page.locator("#temp")).to_have_text("25.00")
        expect(page.locator("#humidity")).to_have_text("70.00")
        page.screenshot(path=str(ROOT / "climate-browser.png"),full_page=True)
        page.locator("#unified-input").fill("{}")
        with page.expect_response(lambda r: r.url.endswith("/api/v1/climate/unified")) as rejected:
            page.locator("#unified-run").click()
        assert rejected.value.status == 422
        expect(page.locator("#unified-status")).to_contain_text("خطا")
        expect(page.locator("#unified-output")).to_have_text("")
        assert page.locator("#farm-run").count() == 0
        assert page.evaluate("async () => (await fetch('/v1/farm/review', {method:'POST', headers:{'Content-Type':'application/json'}, body:'{}'})).status") == 404
        browser.close()
