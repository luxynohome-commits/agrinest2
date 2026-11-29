"""Run the compiled nutrition worker directly, without any Agrinest API server.
Python is a test harness only: DBF selection fixture, process launch, assertions.
This does not certify the standalone GUI or native mobile packaging.
"""
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path
from native_bridge import runtime, make_selection, ELEMENTS, dbf, field
import struct

def reference_selection(root,ids):
    _,mf,rows=dbf(root/"substances_win.dbf")
    header,uf,_=dbf(root/"substances_used_win.dbf")
    index={field(r,mf,"NAME"):r for r in rows}
    if set(uf)-set(mf)!={"WEIGHT"}: raise ValueError("Incompatible native DBF schemas")
    output=[]
    for name in ids:
        if name not in index: raise ValueError("Unknown native fertilizer: "+name)
        row=index[name]; rec=bytearray(b" ")
        for key,(_,width) in uf.items():
            if key=="WEIGHT": value=f"{0:{width}.8f}".encode("ascii")
            else:
                off,n=mf[key]; value=row[off:off+n]
            if len(value)!=width: raise ValueError("Incompatible DBF width")
            rec.extend(value)
        output.append(rec)
    header=bytearray(header); struct.pack_into("<I",header,4,len(output))
    (root/"reference-selected.dbf").write_bytes(header+b"".join(output)+b"\x1a")


class NativeIsolationTests(unittest.TestCase):
    def test_direct_binary_without_central_api(self):
        root, exe = runtime()
        ids=["Potassium Nitrate","Potassium Monobasic Phosphate",
             "Potassium Sulfate","Ammonium Chloride",
             "Magnesium Sulfate (Heptahydrate)","Calcium Nitrate (ag grade)"]
        targets={"NO3_N":100,"NH4_N":10,"P":30,"K":150,"Mg":35,"Ca":100,"S":50}
        with tempfile.TemporaryDirectory(prefix="hb-isolation-") as tmp:
            job=Path(tmp)/"native"
            shutil.copytree(root,job,ignore=shutil.ignore_patterns("central-output.tsv"))
            make_selection(job,ids) # Test fixture only; no recipe or API calls.
            (job/"central-input.txt").write_text("\n".join(str(v) for v in
                 [1000]+[targets.get(k,0) for k in ELEMENTS]+[0]*16)+"\n",encoding="ascii")
            env=dict(os.environ,AGRINESRO_NATIVE_JOB="1",HOME=tmp,XDG_CONFIG_HOME=tmp,APPDATA=tmp,LOCALAPPDATA=tmp)
            for k in ("PYTHONPATH","PYTHONHOME","AGRINESRO_NATIVE_RUNTIME","AGRINESRO_CLIMATE_URL","AGRINESRO_SOIL_URL","AGRINESRO_NUTRITION_URL"):
                env.pop(k,None)
            def launch(*args):
                cmd=[str(job/exe.name),*args]
                if os.name!="nt": cmd=["xvfb-run","-a"]+cmd
                p=subprocess.run(cmd,cwd=job,env=env,capture_output=True,text=True,encoding="utf-8",errors="replace",timeout=120)
                self.assertEqual(p.returncode,0,p.stdout+p.stderr)
                return p
            def recipe(channels):
                stock=job/"central-stock.txt"; stock.unlink(missing_ok=True)
                if channels:
                    lines=[str(len(channels)),channels]
                    for i,t in enumerate(channels):
                        lines.extend((str(100+i),"20"))
                    lines.extend(name+"\t"+channels[i%len(channels)] for i,name in enumerate(ids))
                    stock.write_text("\n".join(lines)+"\n",encoding="utf-8")
                (job/"central-output.tsv").unlink(missing_ok=True)
                result=launch("--central-job")
                self.assertIn("HB_API_COMPLETED",result.stdout)
                return [s.split("\t") for s in (job/"central-output.tsv").read_text(encoding="utf-8").splitlines()]
            reference_selection(job,ids)
            direct=recipe("")
            self.assertEqual((job/"central-selected.dbf").read_bytes(),(job/"reference-selected.dbf").read_bytes())
            base=[r for r in direct if r[0] in ("SALT","NUTRIENT","EC","TOTAL_SALT_G")]
            self.assertEqual(sum(r[0]=="NUTRIENT" for r in direct),16)
            self.assertEqual(sum(r[0]=="SALT" for r in direct),len(ids))
            self.assertTrue(any(float(r[4])>0 for r in direct if r[0]=="SALT"))
            for channels in ("AB","ABCDEFGH"):
                result=recipe(channels)
                self.assertEqual([r for r in result if r[0] in ("SALT","NUTRIENT","EC","TOTAL_SALT_G")],base)
                self.assertEqual({r[1] for r in result if r[0]=="TANK"},set(channels))
                carrier=next(float(r[1]) for r in result if r[0]=="CARRIER")
                self.assertAlmostEqual(carrier+sum(float(r[2]) for r in result if r[0]=="TANK"),1000,places=7)
            # The migrated calculations also execute directly as native commands.
            rows=[
                ["CONVERT","Fe","ug/L",1000,1],
                ["FERTILIZER_PART","test",.5,1000,.8,*([25]*16)],
                ["WATER_PARTS",1,"well",1,*([30]*16)],
                ["LEDGER_TOTAL","Ca",80,80,1,1,30,50],
                ["STOCK_DELIVERY",1000,1,"A",10,5,1,"salt",.5],
                ["INVENTORY_BUNDLES",2,1,0],
                ["INVENTORY_CHECK",1,1,0,"salt",.5,1,"Ca",80,70,90],
                ["INVENTORY_RANK",2,1,1,1,1,2,-3,1,1,1,1,2],
                ["SCREEN",.1,10,20,1,"KNO3","-",0,0,0,0],
                ["SCREEN_TANK",10,1000,1,"within_single_salt_reference","-",50],
                ["SCREEN_ALL",1,1,.5,1,.5,0,1,200],
            ]
            inp=job/"isolation-input.tsv"; out=job/"isolation-output.tsv"
            inp.write_text("\n".join("\t".join(map(str,r)) for r in rows)+"\n",encoding="utf-8")
            launch("--central-math",str(inp),str(out))
            r=[s.split("\t") for s in out.read_text(encoding="utf-8").splitlines()]
            self.assertEqual(len(r),len(rows))
            self.assertEqual(r[0],["Fe","1"])
            self.assertAlmostEqual(float(r[1][1]),100)
            self.assertAlmostEqual(float(r[2][1]),30)
            self.assertAlmostEqual(float(r[3][3]),80)
            self.assertAlmostEqual(float(r[4][5]),.25)
            self.assertEqual(r[5],["12","1","1","0"])
            self.assertEqual(r[6][0],"ACCEPT")
            self.assertEqual(r[7],["1","1","1"])
            self.assertAlmostEqual(float(r[8][0]),10)
            self.assertAlmostEqual(float(r[9][2]),200)
            self.assertEqual(r[10],["0","200","1"])
            print("Native isolation: direct/AB/eight and migrated arithmetic executed without central API",flush=True)
