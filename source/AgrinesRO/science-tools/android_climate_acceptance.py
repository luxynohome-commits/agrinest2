"""Android emulator: real WebView -> trusted local HTTPS -> scientific API.
Requires CI-only certificate and prebuilt nutrition UI. No production trust changes.
"""
import re
import subprocess
import time
import unicodedata
import xml.etree.ElementTree as ET
from pathlib import Path

PKG="ir.agrinest.agrinesro_nutrition"

def adb(*args):
    return subprocess.check_output(["adb",*args],text=True,encoding="utf-8",errors="replace")

def dump():
    adb("shell","uiautomator","dump","/sdcard/agrinesro-ci.xml")
    return ET.fromstring(adb("shell","cat","/sdcard/agrinesro-ci.xml"))

def normalize(text):
    return " ".join("".join(char for char in text if unicodedata.category(char) != "Cf").split())

def bounds(node):
    return tuple(map(int, re.findall(r"-?\d+", node.attrib["bounds"])))

def find(label, seconds=60, scroll=False, contains=False, editable=False):
    end=time.monotonic()+seconds
    while time.monotonic()<end:
        root=dump()
        for node in root.iter("node"):
            values = tuple(normalize(node.get(field) or "") for field in ("text", "content-desc"))
            match = any(label in x for x in values) if contains else label in values
            if match and (not editable or node.get("class") == "android.widget.EditText"):
                # WebView exposes offscreen nodes with empty or inverted
                # rectangles. ADB taps on those coordinates miss the input.
                x1, y1, x2, y2 = bounds(node)
                if x1 < x2 and y1 < y2:
                    return node
        if scroll:
            size=adb("shell","wm","size")
            w,h=map(int,re.findall(r"(\d+)x(\d+)",size)[-1])
            adb("shell","input","swipe",str(w//2),str(int(h*.69)),str(w//2),str(int(h*.48)),"450")
        time.sleep(1)
    Path("android-climate-ui.xml").write_text(ET.tostring(root, encoding="unicode"), encoding="utf-8")
    raise AssertionError("Visible UI element missing: "+label)

def tap(label,scroll=False,editable=False):
    node=find(label,scroll=scroll,contains=editable,editable=editable)
    x1,y1,x2,y2=bounds(node)
    adb("shell","input","tap",str((x1+x2)//2),str((y1+y2)//2))

def main():
    adb("reverse","tcp:8443","tcp:8443")
    adb("shell","am","start","-W","-n",PKG+"/.MainActivity")
    tap("اقلیم")
    find("۱. ورود دستی قرائت اقلیم",scroll=True)
    # Enter real test values explicitly; production form must remain blank.
    for label,value in (("دمای هوای داخل","25"),("رطوبت نسبی داخل","50"),("دمای برگ","23")):
        tap(label,scroll=True,editable=True)
        adb("shell","input","text",value)
        if re.search(r"mInputShown=true|mIsInputViewShown=true", adb("shell", "dumpsys", "input_method")):
            adb("shell","input","keyevent","4")
    tap("تحلیل همین قرائت دستی",scroll=True)
    find("VPD برگ: 1.23 kPa",scroll=True,contains=True)
    root=dump()
    Path("android-climate-ui.xml").write_text(ET.tostring(root,encoding="unicode"),encoding="utf-8")
    with open("android-climate.png","wb") as output:
        subprocess.run(["adb","exec-out","screencap","-p"],stdout=output,check=True)
    assert adb("shell","pidof",PKG).strip()
    print("Actual Android WebView manual leaf VPD result: 1.23 kPa")

if __name__=="__main__":
    main()
