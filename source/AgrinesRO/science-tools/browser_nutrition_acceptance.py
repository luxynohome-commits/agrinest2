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
from urllib.parse import urljoin
from pathlib import Path
from unittest.mock import patch
from playwright.sync_api import sync_playwright
import test_yara_soil_pepper_21666 as fixtures

ROOT = Path(__file__).resolve().parent
from contextlib import contextmanager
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


with desktop_url("nutrition_desktop.py", os.environ.copy()) as url:
    assert url.endswith("/nutrition/")
    with sync_playwright() as pw:
        browser = pw.chromium.launch()
        page = browser.new_page(viewport={"width": 1280, "height": 900})
        page.goto(url + "?lang=en", wait_until="domcontentloaded")
        page.locator('select[data-unit]').first.wait_for(timeout=30000)
        from playwright.sync_api import expect
        batch = page.locator('input[name="batch"]')
        batch.fill("bilingual-check")
        language = page.locator(".language-control select")
        expect(language).to_have_value("en")
        language.select_option("fa")
        language.select_option("en")
        expect(page.locator("html")).to_have_attribute("dir", "ltr")
        expect(page.get_by_role("heading", name="Nutrition workspace")).to_be_visible()
        expect(batch).to_have_value("bilingual-check")
        page.reload(wait_until="domcontentloaded")
        expect(language).to_have_value("en")
        language.select_option("fa")
        expect(page.locator("html")).to_have_attribute("dir", "rtl")
        page.reload(wait_until="domcontentloaded")
        expect(language).to_have_value("fa")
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
        for mode in ("0", "1", "2", "8"):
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
        system = page.locator('select[name="system"]')
        substrate = page.locator('select[name="substrate"]')
        crop = page.locator('select[name="crop"]')
        stage = page.locator('select[name="growth-stage"]')
        formula = page.locator('select[name="formula-profile"]')
        for crop_id, system_id, substrate_id, stage_id, profile in (
            ("bell_pepper", "soil_fertigation", "soil", "vegetative", "GREENHOUSE-V5-2026-PEPPER-SOIL"),
            ("bell_pepper", "soilless_organic", "cocopeat", "fruit_fill", "YEO-2023-PAPRIKA-COIR-GROUPS-3-6"),
            ("tomato", "soilless_inert", "perlite", "vegetative", "GREENHOUSE-V5-2026-TOMATO-INERT"),
            ("lettuce", "hydroponic_open", "DWC", "vegetative", "GREENHOUSE-V5-2026-LETTUCE-AQUA"),
        ):
            crop.select_option(crop_id)
            system.select_option(system_id)
            substrate.select_option(substrate_id)
            stage.select_option(stage_id)
            formula.select_option(profile)
            with page.expect_response(lambda r: r.url.endswith("/research-profile/draft")) as draft:
                page.get_by_role("button", name="بارگذاری اهداف مرجع").click()
            assert draft.value.status == 200, draft.value.text()
            expect(page.locator('[name="source-reference"]')).to_have_value(draft.value.json()["targets_reference"])
            assert draft.value.json()["targets"]
        crop.select_option("bell_pepper")
        system.select_option("soilless_inert")
        substrate.select_option("perlite")
        stage.select_option("vegetative")
        expect(formula).to_have_value("")
        # Real bank endpoint, source provenance, read-only separation and language.
        bank_button = page.get_by_role("button", name="بانک مرجع علمی فرمول‌ها")
        with page.expect_response(lambda r: "/nutrition/reference-bank?" in r.url) as bank_response:
            bank_button.click()
        assert bank_response.value.status == 200
        bank_data = bank_response.value.json()
        assert bank_data["formulas"]
        assert any(row["active_profile_id"] for row in bank_data["formulas"])
        # The selected pepper crop can have only linked SQLite rows; verify
        # reference-only separation on the complete real bank instead.
        all_bank = page.request.get(urljoin(url, "/api/v1/nutrition/reference-bank"))
        assert all_bank.status == 200, all_bank.text()
        all_records = all_bank.json()["formulas"]
        assert any(not row["selectable_for_research_draft"] and not row["active_profile_id"]
                   for row in all_records)
        assert all(row["selectable_for_research_draft"] == bool(row["active_profile_id"])
                   for row in all_records)
        panel = page.get_by_role("region", name="بانک مرجع علمی فرمول‌ها")
        expect(panel).to_contain_text("YEO-2023-PAPRIKA-COIR-GROUPS-3-6")
        expect(formula).to_have_value("")
        language.select_option("en")
        expect(page.get_by_role("region", name="Scientific formula reference bank")).to_contain_text("Additional research profiles")
        expect(formula).to_have_value("")
        language.select_option("fa")
        bank_button.click()
        for name, value in {
            "batch": "acceptance-1", "zone": "test-zone", "volume": "1000",
            "well-ref": "engineering fixture", "well-report": "test-01",
            "well-ph": "7", "source-reference": "engineering fixture",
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
        assert "temperature_c" not in preview.value.json()["sources"][0]["laboratory_panel"]
        page.locator('[name="well-ec"]').fill("0.6")
        page.locator('[name="well-ec-basis"]').select_option("raw")
        page.locator('[name="well-temp"]').fill("35")
        page.locator('[name="well-ec-coeff"]').fill("2")
        page.locator('[name="well-ec-coeff-ref"]').fill("Engineering validation coefficient")
        with page.expect_response(lambda r: r.url.endswith("/water-preview")) as preview:
            page.get_by_role("button", name="بررسی و نمایش آب ورودی HydroBuddy").click()
        assert preview.value.status == 200, preview.value.text()
        conductivity = preview.value.json()["sources"][0]["conductivity"]
        assert math.isclose(conductivity["ec_25c_ds_m"], .5)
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
        result_panel = page.locator(".result")
        expect(result_panel).to_contain_text("نتیجه موتور بومی HydroBuddy؛ اعتبارسنجی مستقل")
        language.select_option("en")
        expect(result_panel).to_contain_text("HydroBuddy native result, not independently verified")
        expect(result_panel).to_contain_text("Sweet pepper")
        expect(page.locator('[name="batch"]')).to_have_value("acceptance-1")
        language.select_option("fa")
        expect(result_panel).to_contain_text("نتیجه موتور بومی HydroBuddy؛ اعتبارسنجی مستقل")
        with page.expect_download() as saved:
            page.get_by_role("button", name="دریافت پرونده JSON").click()
        assert json.loads(saved.value.path().read_text(encoding="utf-8")) == result
        print("Farmer form to native Pascal to downloaded dossier:", result["binary_sha256"],
              dossier["fertilizer_masses_kg"], dossier["modeled_elements_mg_l"]["K"], flush=True)
        page.set_viewport_size({"width": 390, "height": 844})
        for mode, channels in (("1", "A"), ("2", "AB"), ("8", "ABCDEFGH")):
            modes.select_option(mode)
            for tank in channels:
                for name, value in (("factor", "100"), ("capacity", "15"),
                                    ("stock-temp", "20"), ("stock-water", "engineering fixture")):
                    page.locator(f'input[name="{name}{tank}"]').fill(value)
            page.locator('input[name="stock-same-water"]').check()
            page.locator('select[name="assignment-Potassium Nitrate"]').select_option("A")
            with page.expect_response(lambda r: r.url.endswith("/v1/nutrition/review")) as stock:
                page.get_by_role("button", name="محاسبه نسخه HydroBuddy").click()
            assert stock.value.status == 200, stock.value.text()
            stock_dossier = stock.value.json()["result"]["stages"]["nutrition_dossier"]
            assert stock_dossier["fertilizer_masses_kg"] == dossier["fertilizer_masses_kg"]
            plan = stock_dossier["stock_plan"]
            assert set(plan["tanks"]) == set(channels)
            assert math.isclose(plan["carrier_water_l"], 1000 - 10 * len(channels))
            expect(page.locator(".result")).to_contain_text("Potassium Nitrate")
            print("Narrow browser native stock plan:", channels, plan["carrier_water_l"],
                  plan["tanks"]["A"]["injection_l_per_m3_final"], flush=True)
        page.get_by_label("روش تخصیص کود").select_option("optimize")
        with page.expect_response(lambda r: r.url.endswith("/v1/nutrition/review")) as automatic:
            page.get_by_role("button", name="محاسبه نسخه HydroBuddy").click()
        assert automatic.value.status == 200, automatic.value.text()
        auto = automatic.value.json()["result"]["stages"]["nutrition_dossier"]
        assert auto["fertilizer_masses_kg"] == dossier["fertilizer_masses_kg"]
        assert auto["stock_plan"]["assignment_mode"] == "optimize"
        assert math.isclose(auto["stock_plan"]["carrier_water_l"], 920)
        page.set_viewport_size({"width": 1280, "height": 900})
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
        for path in ("/climate", "/v1/climate/physics", "/api/v1/climate/unified"):
            assert page.request.fetch(urljoin(url, path), method="GET" if path == "/climate" else "POST",
                                      data=None if path == "/climate" else {}).status == 404
        browser.close()
