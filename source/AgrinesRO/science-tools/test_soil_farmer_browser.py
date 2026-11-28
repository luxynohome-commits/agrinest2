"""Actual browser form submission of manually transcribed report 43993; no mocked API."""
import json
import subprocess
import sys
import time
from pathlib import Path
from urllib.request import urlopen
from test_soil_extract import report

def create_app():
    from fastapi import FastAPI
    from dashboard import router
    app = FastAPI()
    app.include_router(router)
    return app

def main():
    from playwright.sync_api import sync_playwright
    server=subprocess.Popen([sys.executable,"-m","uvicorn","test_soil_farmer_browser:create_app","--factory","--host","127.0.0.1","--port","8765"],stdout=subprocess.DEVNULL)
    try:
        for _ in range(100):
            try:
                with urlopen("http://127.0.0.1:8765/soil",timeout=1) as r:
                    if r.status==200: break
            except OSError: time.sleep(.1)
        else: raise RuntimeError("Soil web server did not start")
        fixture=report()
        with sync_playwright() as playwright:
            browser=playwright.chromium.launch()
            page=browser.new_page(viewport={"width":390,"height":844},locale="fa-IR")
            page.goto("http://127.0.0.1:8765/soil")
            for k,v in fixture["sample_metadata"].items():
                page.locator("#"+k).fill(v)
            page.locator("#depth-start").fill("0")
            page.locator("#depth-end").fill("30")
            # Crop, stage and interpretation profile are intentionally left unknown:
            # the laboratory report itself does not specify them or nutrient extraction methods.
            for k,row in fixture["measurements"].items():
                page.locator("#"+k+"-value").fill(str(row["value"]))
                page.locator("#"+k+"-method").select_option(row["method"])
                if row.get("lab_status"):
                    page.locator("#"+k+"-status").select_option(row["lab_status"])
            with page.expect_response(lambda r: r.url.endswith("/v1/soil/interpret") and r.request.method=="POST") as response:
                page.locator("#submit").click()
            res=response.value
            assert res.ok, res.text()
            payload=res.json()
            page.locator("#report").wait_for(state="visible")
            assert len(payload["measurements"])==25
            assert payload["sample_metadata"]["lab_number"]=="43993"
            assert payload["derived_metrics"]["salt_class"]=="saline"
            visible=page.locator("#report").inner_text()
            assert "43993" in visible and "5.41" in visible
            Path("soil-farmer-output.json").write_text(json.dumps(payload,ensure_ascii=False,indent=2),encoding="utf-8")
            Path("soil-farmer-visible.txt").write_text(visible,encoding="utf-8")
            page.screenshot(path="soil-farmer-report.png",full_page=True)
            print("FARMER_VISIBLE_BEGIN")
            print(visible)
            print("FARMER_VISIBLE_END")
            print("FARMER_METRICS",json.dumps(payload["derived_metrics"],ensure_ascii=False))
            browser.close()
    finally:
        server.terminate()
        server.wait(timeout=10)

if __name__=="__main__":
    main()
