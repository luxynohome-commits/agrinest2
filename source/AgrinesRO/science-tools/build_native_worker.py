"""Build a native API worker in a separate directory; never modify imported source."""
from pathlib import Path
import argparse, shutil, subprocess, os, xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parent.parent
parser = argparse.ArgumentParser()
parser.add_argument("--lazbuild", default="lazbuild")
parser.add_argument("--output", type=Path, default=ROOT / "native-runtime")
args = parser.parse_args()
out = args.output.resolve()
if out.exists():
    raise SystemExit("Choose an empty output directory; existing runtime will not be overwritten.")
shutil.copytree(ROOT / "hydrobuddy-studio", out)
for item in out.glob("*.obj"): item.unlink()
for item in out.glob("*.compiled"): item.unlink()
# Compile the checked-in Pascal source directly; no build-time source injection.
lpi = out/"agriness_nutrient_studio.lpi"
tree = ET.parse(lpi)
units = tree.getroot().find("./ProjectOptions/Units")
assert units is not None
keep = [u for u in units if u.find("Filename") is not None and u.find("Filename").get("Value","").lower() not in ("ping.pas","add_tissue_analysis.pas")]
for u in list(units): units.remove(u)
for i,u in enumerate(keep): u.tag = "Unit"+str(i); units.append(u)
units.set("Count",str(len(keep)))
flag = tree.getroot().find("./CompilerOptions/Linking/Options/Win32/GraphicApplication")
assert flag is not None
flag.set("Value","False")
tree.write(lpi,encoding="utf-8",xml_declaration=True)
subprocess.run([args.lazbuild,"--build-all","--cpu=x86_64", "--os="+("win64" if os.name=="nt" else "linux"),"--ws="+("win32" if os.name=="nt" else "gtk2"),lpi.name],cwd=out,check=True)
print("Native worker build completed; no calculation or tests executed.")
