"""Submit all three real anonymized reports through the real browser/API and record output."""
import json, subprocess, sys, time
from pathlib import Path
from urllib.request import urlopen
from test_soil_expert import FIX
from test_soil_farmer_browser import create_app
def main():
    from playwright.sync_api import sync_playwright
    server=subprocess.Popen([sys.executable,"-m","uvicorn","test_soil_expert_browser:create_app","--factory","--host","127.0.0.1","--port","8766"],stdout=subprocess.DEVNULL)
    try:
        for _ in range(100):
            try:
                with urlopen("http://127.0.0.1:8766/soil",timeout=1) as r:
                    if r.status==200:break
            except OSError:time.sleep(.1)
        else:raise RuntimeError("server not ready")
        dest=Path("soil-expert-outputs");dest.mkdir(exist_ok=True)
        with sync_playwright() as playwright:
            browser=playwright.chromium.launch()
            for fixture in FIX:
                lab=fixture["sample_metadata"]["lab_number"]
                page=browser.new_page(viewport={"width":1100,"height":900},locale="fa-IR")
                page.goto("http://127.0.0.1:8766/soil")
                for k,v in fixture["sample_metadata"].items():page.locator("#"+k).fill(v)
                page.locator("#depth-start").fill("0");page.locator("#depth-end").fill("30")
                page.locator("#lab_reference_profile").select_option(fixture["lab_reference_profile"])
                for k,row in fixture["measurements"].items():
                    page.locator("#"+k+"-value").fill(str(row["value"]))
                    page.locator("#"+k+"-method").select_option(row["method"])
                    if row.get("lab_status"):page.locator("#"+k+"-status").select_option(row["lab_status"])
                with page.expect_response(lambda r:r.url.endswith("/v1/soil/interpret") and r.request.method=="POST") as response:
                    page.locator("#submit").click()
                res=response.value;assert res.ok,res.text();out=res.json()
                page.locator("#report").wait_for(state="visible")
                assert len(out["expert_sections"])==10 and len(out["measurements"])==14
                assert page.locator("#expert-sections > section").count()==10
                page.locator("#legacy-report").evaluate("(e) => e.open = true")
                visible=page.locator("#expert-sections").inner_text()
                page.locator("#legacy-report").evaluate("(e) => e.open = false")
                assert "جمع‌بندی کارشناسی" in visible and "کربن آلی" in visible
                professional=page.locator("#professional-report").inner_text()
                assert "دستور اجرا" in professional and "کنترل نتیجه" in professional
                assert "با فرض صحت نمونه‌گیری" in page.locator("#report-assumption").inner_text()
                assert "غربالگری مشروط" not in professional and "روش نامشخص" not in professional
                assert not page.locator("#legacy-report").evaluate("(e) => e.open")
                if lab=="7282":
                    assert "فسفر (P)" in professional and "202.67" in professional and "پتاسیم (K)" in professional and "800" in professional
                    assert "نظر آزمایشگاه:" in professional and "MAP" in professional and "۱۲-۱۲-۳۶" in professional
                if lab=="7282":
                    print("SALARI_BROWSER_BEGIN")
                    print(page.locator("#report-assumption").inner_text())
                    print(page.locator("#summary").inner_text())
                    print(professional)
                    print("SALARI_BROWSER_END")
                items=sum(len(s["items"]) for s in out["expert_sections"])
                (dest/(lab+".json")).write_text(json.dumps(out,ensure_ascii=False,indent=2),encoding="utf-8")
                (dest/(lab+".txt")).write_text(professional+"\n\n"+visible,encoding="utf-8")
                page.pdf(path=str(dest/(lab+".pdf")),format="A4",print_background=True)
                print("EXPERT_BROWSER",lab,"sections",len(out["expert_sections"]),"items",items,"visible_chars",len(visible))
                page.close()
            browser.close()
    finally:
        server.terminate();server.wait(timeout=10)
if __name__=="__main__":main()
