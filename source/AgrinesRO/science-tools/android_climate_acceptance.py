"""Android emulator: real WebView -> trusted local HTTPS -> scientific API.
Requires CI-only certificate and prebuilt nutrition UI. No production trust changes.
"""
import re
import subprocess
import time
import xml.etree.ElementTree as ET
from pathlib import Path

PKG="ir.agrinest.agrinesro_nutrition"

def adb(*args):
    return subprocess.check_output(["adb",*args],text=True,encoding="utf-8",errors="replace")

def dump():
    adb("shell","uiautomator","dump","/sdcard/agrinesro-ci.xml")
    return ET.fromstring(adb("shell","cat","/sdcard/agrinesro-ci.xml"))

def find(label, seconds=60, scroll=False):
    end=time.monotonic()+seconds
    while time.monotonic()<end:
        root=dump()
        for node in root.iter("node"):
            if label in (node.get("text"),node.get("content-desc")):
                return node
        if scroll:
            size=adb("shell","wm","size")
            w,h=map(int,re.findall(r"(\d+)x(\d+)",size)[-1])
            adb("shell","input","swipe",str(w//2),str(int(h*.8)),str(w//2),str(int(h*.35)),"450")
        time.sleep(1)
    raise AssertionError("Visible UI element missing: "+label)

def tap(label,scroll=False):
    node=find(label,scroll=scroll)
    x1,y1,x2,y2=map(int,re.findall(r"\d+",node.attrib["bounds"]))
    adb("shell","input","tap",str((x1+x2)//2),str((y1+y2)//2))

def main():
    adb("reverse","tcp:8443","tcp:8443")
    adb("shell","am","start","-W","-n",PKG+"/.MainActivity")
    tap("اقلیم")
    find("ثبت یک قرائت سنسور")
    # Default dashboard inputs are 25 C and 65 percent RH.
    tap("افزودن قرائت به مجموعه",scroll=True)
    tap("تحلیل مجموعه",scroll=True)
    find("1.11",scroll=True)
    root=dump()
    Path("android-climate-ui.xml").write_text(ET.tostring(root,encoding="unicode"),encoding="utf-8")
    with open("android-climate.png","wb") as output:
        subprocess.run(["adb","exec-out","screencap","-p"],stdout=output,check=True)
    assert adb("shell","pidof",PKG).strip()
    print("Actual Android WebView climate VPD result: 1.11 kPa")

if __name__=="__main__":
    main()
