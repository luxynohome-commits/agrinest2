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
lpr = out / "agriness_nutrient_studio.lpr"
src = lpr.read_text(encoding="utf-8-sig")
anchor = "procedure AssignValues ;"
assert src.count(anchor) == 1
src = src.replace(anchor, (Path(__file__).with_name("central_native.inc")).read_text(encoding="utf-8")+"\n"+anchor, 1)
anchor = "  Application.Run;"
assert src.count(anchor) == 1
src = src.replace(anchor, "  if SameText(ParamStr(1),'--central-job') then begin RunCentralJob; Halt(0); end;\n"+anchor,1)
if os.name != "nt":
    src = src.replace("{$R *.res}", "{$IFDEF WINDOWS}{$R *.res}{$ENDIF}", 1)
    for table in ("waterquality","formulations","substances","substances_used","tissue_analysis"):
        src = src.replace("'"+table+"_unix.dbf'", "'"+table+"_win.dbf'",1)
lpr.write_text(src,encoding="utf-8")
main = out / "hb_main.pas"
src = main.read_text(encoding="utf-8-sig")
anchor = "implementation"
assert src.count(anchor) == 1
src = src.replace(anchor, anchor + """
procedure ShowMessage(const Msg: String);
begin
  if GetEnvironmentVariable('AGRINESRO_NATIVE_JOB') = '1' then
    WriteLn('HB_NOTICE ', StringReplace(Msg, LineEnding, ' ', [rfReplaceAll]))
  else Dialogs.ShowMessage(Msg);
end;
""",1)
# The completion marker must remain independent of the selected UI language.
anchor = "  if CheckBox3.Checked = false then\n  ShowMessage(UIText('محاسبه انجام شد.', 'Calculation completed.'));"
if src.count(anchor) != 1:
    raise RuntimeError("Expected exactly one bilingual calculation completion anchor in hb_main.pas")
src = src.replace(anchor, "  if GetEnvironmentVariable('AGRINESRO_NATIVE_JOB') = '1' then WriteLn('HB_API_COMPLETED');\n"+anchor,1)
main.write_text(src,encoding="utf-8")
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
