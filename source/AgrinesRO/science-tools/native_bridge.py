"""Shared HydroBuddy V4.2 worker transport. No alternative optimizer."""
from datetime import date
from pathlib import Path
from contextlib import closing
import sqlite3
import os, json, struct, math, re, shutil, subprocess, tempfile, hashlib
from fastapi import APIRouter, HTTPException
from pydantic import StrictBool, StrictStr
from typing_extensions import NotRequired, TypedDict

ROOT = Path(__file__).resolve().parent.parent
STUDIO = ROOT / "hydrobuddy-studio"
BANKS = ROOT.parent.parent / "preserved-banks"
ELEMENTS = ("NO3_N","NH4_N","P","K","Mg","Ca","S","Fe","Mn","Zn","B","Cu","Si","Mo","Na","Cl")
# Convert measured ion mass to elemental mass; equivalent weights only for defined ions.
SPECIES = {k:(k,1.0,None) for k in ELEMENTS}
SPECIES.update({"NO3":("NO3_N",14.0067/62.0049,1),"NH4":("NH4_N",14.0067/18.0385,1),
 "SO4":("S",32.065/96.06,2),"PO4":("P",30.9738/94.9714,None),
 "NO3-N":("NO3_N",1.0,1),"NH4-N":("NH4_N",1.0,1),"SO4-S":("S",1.0,2),"PO4-P":("P",1.0,None)})
MASS = {"NO3":62.0049,"NH4":18.0385,"SO4":96.06,"PO4":94.9714,"NO3_N":14.0067,"NH4_N":14.0067,"NO3-N":14.0067,"NH4-N":14.0067,"SO4-S":32.065,"PO4-P":30.9738,"P":30.9738,"K":39.0983,"Ca":40.078,"Mg":24.305,"Na":22.98977,"Cl":35.45,"S":32.065,"Fe":55.845,"Mn":54.938,"Zn":65.38,"Cu":63.546,"B":10.81,"Mo":95.95,"Si":28.085}
CHARGE = {"K":1,"Na":1,"Cl":1,"Ca":2,"Mg":2,"NO3_N":1,"NH4_N":1}
router = APIRouter()
def number(value):
    if type(value) not in (int,float) or not math.isfinite(value) or value < 0:
        raise ValueError("Nonnegative finite numeric value required")
    return float(value)
def dbf(path):
    raw=path.read_bytes()
    count,head,width=struct.unpack_from("<IHH",raw,4)
    if raw[0]!=4 or len(raw)<head+count*width: raise ValueError("Invalid dBASE VII table")
    fields={}; offset=1
    for pos in range(68,head-1,48):
        d=raw[pos:pos+48]; name=d[:32].split(b"\0",1)[0].decode("ascii")
        fields[name]=(offset,d[33]); offset+=d[33]
    if offset!=width: raise ValueError("Invalid DBF record width")
    rows=[raw[head+i*width:head+(i+1)*width] for i in range(count)]
    return raw[:head],fields,[r for r in rows if r[:1]==b" "]
def field(row,fields,key):
    o,n=fields[key]; return row[o:o+n].decode("cp850").strip()
def catalog():
    _,fields,rows=dbf(STUDIO/"substances_win.dbf")
    result={}
    for row in rows:
        name=field(row,fields,"NAME")
        if name in result: raise ValueError("Duplicate native material name")
        result[name]={"formula":field(row,fields,"FORMULA")}
    return result
def make_selection(root,ids):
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
    (root/"central-selected.dbf").write_bytes(header+b"".join(output)+b"\x1a")
def native_math(rows):
    """Transport a batch of math operations to the same compiled HydroBuddy binary."""
    if not rows:
        return []
    root, exe = runtime()
    with tempfile.TemporaryDirectory(prefix="agrinesro-math-") as tmp:
        inp, out = Path(tmp)/"input.tsv", Path(tmp)/"output.tsv"
        def token(value):
            if value is None: return ""
            value = str(value)
            if any(ch in value for ch in "\t\r\n"):
                raise ValueError("Invalid native math input")
            return value
        inp.write_text("\n".join("\t".join(token(v) for v in row) for row in rows)+"\n", encoding="utf-8")
        command = [str(exe), "--central-math", str(inp), str(out)]
        if os.name != "nt" and not os.environ.get("DISPLAY"):
            command = ["xvfb-run", "-a"] + command
        proc = subprocess.run(command, cwd=root, capture_output=True, timeout=30)
        if not out.is_file():
            raise RuntimeError("Native math worker did not return a result; rebuild HydroBuddy")
        results = [line.split("\t") for line in out.read_text(encoding="utf-8").splitlines()]
        if proc.returncode:
            if len(results) == 1 and len(results[0]) == 2 and results[0][0] == "ERROR":
                raise ValueError(results[0][1])
            raise RuntimeError("Native math calculation failed")
        if len(results) != len(rows):
            raise RuntimeError("Incomplete native math result")
        return results

def water_panel(panel):
    # Future OCR writes exactly this confirmed observation contract; it cannot bypass confirmation.
    if panel.get("human_confirmed") is not True or not panel.get("lab_reference"):
        raise ValueError("Water analysis must be human-confirmed and referenced")
    result={}; ignored=[]; seen=set(); operations=[]
    if panel.get("density_kg_l") is not None and number(panel["density_kg_l"])<=0:
        raise ValueError("Positive water density required")
    if panel.get("temperature_c") is not None and number(panel["temperature_c"])>60:
        raise ValueError("Water temperature outside input range")
    if panel.get("alkalinity_mg_l_as_caco3") is not None:
        number(panel["alkalinity_mg_l_as_caco3"])
    for row in panel["observations"]:
        name=row["analyte"]; v=number(row["value"]); unit=row["unit"]
        if name in seen: raise ValueError("Duplicate water measurement: "+name)
        seen.add(name)
        if name in ("pH","EC","HCO3","CO3"):
            if name=="pH" and (v>14 or unit not in ("unitless","pH")):
                raise ValueError("Invalid pH measurement or unit")
            if name=="EC" and unit not in ("dS/m","mS/cm","µS/cm","μS/cm","uS/cm","mS/m"):
                raise ValueError("Invalid EC unit")
            if name in ("HCO3","CO3") and unit not in ("mg/L","ppm","ug/L","mmol/L","µmol/L","μmol/L","umol/L","meq/L"):
                raise ValueError("Invalid carbonate concentration unit")
            if name in ("HCO3","CO3") and panel.get("alkalinity_mg_l_as_caco3") is not None:
                raise ValueError("Enter carbonate species or total alkalinity, not both")
            ignored.append(name); continue
        if not isinstance(name,str) or not isinstance(unit,str):
            raise ValueError("Invalid water analyte or unit")
        density = number(panel.get("density_kg_l",1.0)) if unit=="ppm" else 1.0
        operations.append(("CONVERT",name,unit,v,density))
    for row in native_math(operations):
        if len(row)!=2 or row[0] not in ELEMENTS: raise RuntimeError("Invalid native water result")
        key, value = row
        if key in result: raise ValueError("Duplicate elemental water reading: "+key)
        result[key]=number(float(value))
    if not result: raise ValueError("At least one supported water measurement is required")
    return result,ignored
EC_TO_DS_M = {"dS/m": 1, "mS/cm": 1, "µS/cm": .001, "μS/cm": .001,
              "uS/cm": .001, "mS/m": .01}


def conductivity_evidence(panel):
    observation = next((row for row in panel["observations"] if row["analyte"] == "EC"), None)
    if observation is None:
        return None
    temperature = panel.get("temperature_c")
    basis = observation.get("temperature_basis", "unknown")
    coefficient = observation.get("linear_coefficient_pct_per_c")
    reference = observation.get("coefficient_reference")
    if basis not in ("unknown", "at_25c", "raw"):
        raise ValueError("Invalid EC temperature basis")
    if coefficient is not None or reference is not None:
        if basis != "raw" or not isinstance(reference, str) or not reference.strip():
            raise ValueError("EC correction requires raw EC and a documented coefficient")
        coefficient = number(coefficient)
        if coefficient == 0:
            raise ValueError("EC correction coefficient must be positive")
    correction = basis == "raw" and temperature is not None and coefficient is not None
    result, = native_math([("EC",observation["unit"],number(observation["value"]), temperature if correction else None, coefficient if correction else None)])
    if len(result)!=2: raise RuntimeError("Invalid native EC result")
    value = number(float(result[0]))
    adjusted = None
    status = "basis_unknown"
    if basis == "at_25c":
        adjusted, status = value, "reported_at_25c"
    elif basis == "raw":
        status = "missing_correction_inputs"
        if correction:
            adjusted = number(float(result[1]))
            status = "linear_correction"
    return {"reported_ds_m": value, "measurement_temperature_c": temperature,
            "ec_25c_ds_m": adjusted, "status": status,
            "linear_coefficient_pct_per_c": coefficient, "coefficient_reference": reference}


def prepare_water_mix(mix, panels, *, require_confirmation=False, preview=False):
    """Exact same elemental conversion and volume-weighting for preview and native input."""
    if not isinstance(mix,dict) or mix.get("mode","fixed")!="fixed":
        raise ValueError("Only fixed water fractions are connected to HydroBuddy")
    sources=mix["sources"]
    if not isinstance(sources,list) or not 1<=len(sources)<=32 or not isinstance(panels,dict):
        raise ValueError("Provide water sources and confirmed laboratory panels")
    ids=[source["id"] for source in sources]
    if any(not isinstance(k,str) or not k.strip() for k in ids) or len(set(ids))!=len(ids):
        raise ValueError("Water source identifiers must be nonempty and unique")
    if set(ids)!=set(panels):
        raise ValueError("Laboratory panels must match selected water sources")
    shares=[number(source["fraction"]) for source in sources]
    if any(v>1 for v in shares) or not math.isclose(sum(shares),1,rel_tol=0,abs_tol=1e-8):
        raise ValueError("Water fractions must be in 0..1 and sum to one")
    mix_row=["MIX",len(sources)]
    warnings=[]; evidence=[]; incomplete=False
    for source,share in zip(sources,shares):
        sid=source["id"]; panel=panels[sid]
        if not isinstance(panel,dict) or not isinstance(panel.get("lab_reference"),str) or not panel["lab_reference"].strip():
            raise ValueError("Nonempty lab reference required")
        if not isinstance(panel.get("observations"),list) or not panel["observations"]:
            raise ValueError("Water measurements required")
        values,ignored=water_panel(panel)
        missing=sorted(set(ELEMENTS)-values.keys())
        if share>0 and missing:
            incomplete=True
        if any(row.get("unit")=="ppm" for row in panel["observations"]) and "density_kg_l" not in panel:
            warnings.append(sid+": ppm converted using approximate dilute-water density 1 kg/L")
        if missing:
            warnings.append(sid+": unreported elements treated as zero for native calculation: "+", ".join(missing))
        if ignored or panel.get("alkalinity_mg_l_as_caco3") is not None:
            warnings.append(sid+": pH, EC and alkalinity are input evidence, not modeled by the native 16-element calculation")
        mix_row.extend([share,*[values.get(k,0.0) for k in ELEMENTS]])
        evidence.append({"id":sid,"fraction":share,"measured_elements_mg_l":values,
            "unreported_elements":missing,"ignored_for_native":ignored,"laboratory_panel":panel,
            "conductivity":conductivity_evidence(panel)})
    if require_confirmation and incomplete and not preview:
        raise ValueError("Missing water elements require explicit confirmation of the native zero-input assumption")
    result, = native_math([mix_row])
    if len(result)!=len(ELEMENTS): raise RuntimeError("Incomplete native mixed water result")
    water={k:number(float(v)) for k,v in zip(ELEMENTS,result)}
    return water,warnings,{"sources":evidence,"native_water_input_mg_l":water,
        "requires_missing_confirmation":incomplete,"warnings":warnings,
        "field_use_approved":False,"calculation":"elemental mass per volume; fixed fractions only"}

@router.post("/api/v1/nutrition/water-preview")
def water_preview(payload: dict):
    try:
        _,_,evidence=prepare_water_mix(payload["water_mix"],payload["lab_sources"],preview=True)
        return evidence
    except (ValueError,KeyError,TypeError,ArithmeticError) as exc:
        raise HTTPException(422, str(exc)) from None

def runtime():
    root=Path(os.environ.get("AGRINESRO_NATIVE_RUNTIME",str(ROOT/"native-runtime"))).resolve()
    exe=root/("agriness_nutrient_studio.exe" if os.name=="nt" else "agriness_nutrient_studio")
    if not exe.is_file(): raise RuntimeError("Native Studio worker not built or installed")
    return root,exe
def stock_contract(stock, ids, volume):
    if stock is None: return None
    if stock.get("same_water_basis") is not True:
        raise ValueError("Confirm that stock and carrier share the analyzed water basis")
    if "supplied_limits" in stock:
        raise ValueError("External solubility limits are not part of the native prescription")
    factors=stock["dilution_factor_by_tank"]; keys=set(factors)
    count=len(keys)
    if not 1<=count<=8 or not keys.issubset(set("ABCDEFGH")):
        raise ValueError("Specify one to eight distinct active channels A through H")
    mode = stock.get("assignment_mode", "manual")
    assignment = stock["assignment"]
    if mode == "optimize":
        if assignment != {}:
            raise ValueError("Automatic assignment requires an empty manual assignment")
        assignment = None
    elif mode != "manual" or set(assignment)!=set(ids) or any(t not in keys for t in assignment.values()):
        raise ValueError("Assign each selected fertilizer to exactly one active tank")
    if any(not name or any(c in name for c in "\t\r\n") for name in ids):
        raise ValueError("Invalid native stock material name")
    for key in ("capacity_l_by_tank","temperature_c_by_tank","stock_water_reference"):
        if set(stock[key])!=keys: raise ValueError("Tank parameters must cover every channel")
    tanks={}
    for t in sorted(keys):
        f=number(factors[t]); cap=number(stock["capacity_l_by_tank"][t]); temp=number(stock["temperature_c_by_tank"][t])
        ref=stock["stock_water_reference"][t]
        if f<=1 or cap<=0 or temp>60 or not isinstance(ref,str) or not ref.strip():
            raise ValueError("Invalid factor, capacity, temperature or water reference: "+t)
        if volume/f>cap+1e-8: raise ValueError("Tank capacity exceeded: "+t)
        tanks[t]={"factor":f,"capacity_l":cap,"temperature_c":temp,"water_reference":ref}
    if sum(volume/t["factor"] for t in tanks.values())>volume+1e-8:
        raise ValueError("Total stock volume exceeds final solution")
    return tanks,assignment

def batch_cost(formulation, masses, volume_l):
    """Value actual native masses and the final water volume on the confirmed common water basis."""
    fertilizers = formulation["fertilizers"]
    sources = formulation["water_mix"]["sources"]
    context = formulation.get("price_context")
    if context is None and not any("price_per_kg" in f for f in fertilizers) and not any("price_per_m3" in w for w in sources):
        return None
    if not isinstance(context, dict) or not re.fullmatch(r"[A-Z]{3}", str(context.get("currency", ""))):
        raise ValueError("Provide a three-letter currency for batch prices")
    valuation_date = context.get("valuation_date")
    if not isinstance(valuation_date, str) or date.fromisoformat(valuation_date).isoformat() != valuation_date:
        raise ValueError("Provide a valuation date in YYYY-MM-DD format")

    rows=[("fertilizer",masses[row["id"]],number(row["price_per_kg"]) if "price_per_kg" in row else "-") for row in fertilizers]
    rows.extend(("water",row["fraction"],number(row["price_per_m3"]) if "price_per_m3" in row else "-") for row in sources)
    response,=native_math([["COST",volume_l,len(rows),*[value for row in rows for value in row]]])
    if len(response)!=len(rows)+1: raise RuntimeError("Incomplete native cost result")
    values=[None if v=="-" else number(float(v)) for v in response]
    salts={row["id"]:values[i] for i,row in enumerate(fertilizers)}
    water={row["id"]:values[len(fertilizers)+i] for i,row in enumerate(sources)}
    return {"currency": context["currency"], "valuation_date": valuation_date,
            "fertilizer_cost_by_id": salts, "water_cost_by_id": water,
            "total_batch_cost": values[-1]}

def solve(request):
    f=request["formulation"]
    if request.get("water_input_contract")=="farmer_v1":
        validate_farmer_context(f)
        if not all(isinstance(request.get(k),str) and request[k].strip() for k in ("batch_id","zone_id")):
            raise ValueError("Batch and zone identifiers are required")
    provenance = validate_formula_selection(request)
    excluded = {"stock_delivery_audit", "chemistry_feedback", "stock_screen_water_l_by_tank", "soil_context"}
    if excluded.intersection(request) or excluded.intersection(f):
        raise ValueError("Soil diagnosis and independent review inputs are not part of the HydroBuddy prescription")
    volume=number(f["volume_l"])
    if volume<=0: raise ValueError("Positive solution volume required")
    targets={}
    for k,v in f["targets"].items():
        if k not in ELEMENTS or set(v)!={"value_mg_l"}: raise ValueError("Unsupported target or constraints")
        targets[k]=number(v["value_mg_l"])
    if not any(targets.values()): raise ValueError("Nonzero targets required")
    ids=[x["id"] for x in f["fertilizers"]]
    if not ids or len(ids)!=len(set(ids)) or len(ids)>200: raise ValueError("Select unique native fertilizers")
    stock=stock_contract(request.get("stock"),ids,volume)
    water,warnings,water_evidence=prepare_water_mix(f["water_mix"],request["lab_sources"],
        require_confirmation=(request.get("water_input_contract")=="farmer_v1" and request.get("accept_missing_water_elements") is not True))
    warnings = list(warnings)
    water_target_comparison = {}
    for element, target in targets.items():
        missing_sources = [source["id"] for source in water_evidence["sources"]
                           if source["fraction"] > 0 and element in source["unreported_elements"]]
        water_target_comparison[element] = {
            "target_mg_l": target, "reported_water_mg_l": water[element],
            "unreported_sources": missing_sources,
        }
    missing_targets=sorted(set(ELEMENTS)-targets.keys())
    if missing_targets:
        if request.get("water_input_contract")=="farmer_v1" and request.get("accept_missing_targets") is not True:
            raise ValueError("Unspecified targets are passed as zero to the native worker; explicit confirmation required")
        warnings.append("Unspecified native targets set to zero: "+", ".join(missing_targets))
    root,exe=runtime()
    with tempfile.TemporaryDirectory(prefix="agrinesro-native-") as tmp:
        job=Path(tmp)/"job"
        shutil.copytree(root, job, ignore=shutil.ignore_patterns("central-output.tsv"))
        make_selection(job,ids)
        (job/"central-input.txt").write_text("\n".join(format(v,".16g") for v in [volume]+[targets.get(k,0) for k in ELEMENTS]+[water[k] for k in ELEMENTS])+"\n",encoding="ascii")
        stock_path=job/"central-stock.txt"
        stock_path.unlink(missing_ok=True)
        native_stock = stock is not None
        if native_stock:
            tank_defs,assignment=stock
            stock_lines=[str(len(tank_defs)), "".join(tank_defs)]
            for t in tank_defs.values(): stock_lines.extend([format(t["factor"],".16g"),format(t["capacity_l"],".16g")])
            if assignment is None:
                stock_lines.append("AUTO")
            else:
                stock_lines.extend(name+"\t"+tank for name,tank in assignment.items())
            stock_path.write_text("\n".join(stock_lines)+"\n",encoding="utf-8")
        env=dict(os.environ,AGRINESRO_NATIVE_JOB="1",HOME=tmp,XDG_CONFIG_HOME=tmp,APPDATA=tmp,LOCALAPPDATA=tmp)
        command=[str(job/exe.name),"--central-job"]
        if os.name!="nt": command=["xvfb-run","-a"]+command
        proc=subprocess.run(command,cwd=job,env=env,capture_output=True,timeout=120)
        log=proc.stdout.decode("utf-8",errors="replace")
        if proc.returncode or "HB_API_COMPLETED" not in log or not (job/"central-output.tsv").is_file():
            errors=[x[13:] for x in log.splitlines() if x.startswith("HB_API_ERROR ")]
            notices=[x[10:] for x in log.splitlines() if x.startswith("HB_NOTICE ")]
            detail="; ".join((errors or notices)[-3:])
            if errors and "Automatic assignment requires separate active tanks" in detail:
                raise ValueError(detail)
            raise RuntimeError("Native calculation failed or returned incomplete output"+(": "+detail if detail else ""))
        warnings.extend(x[10:] for x in log.splitlines() if x.startswith("HB_NOTICE "))
        masses={}; nutrients={}; deviations={}; ec=None; tank_rows={}; salt_rows={}; carrier=None; total_salt=None
        nutrient_indices = {str(i): name for i, name in enumerate(ELEMENTS, start=1)}
        for line in (job/"central-output.tsv").read_text(encoding="utf-8",errors="strict").splitlines():
            parts=line.split("\t")
            if parts[0]=="SALT" and len(parts)==5:
                _,name,value,unit,kg=parts
                if name not in ids or name in masses: raise RuntimeError("Native material identity mismatch")
                if unit!="g": raise ValueError("Liquid or non-gram materials need separate native unit display")
                masses[name]=number(float(kg))
                if not math.isclose(masses[name]*1000,number(float(value)),rel_tol=1e-8,abs_tol=1e-7):
                    raise RuntimeError("Native gram/kilogram mismatch")
            elif parts[0]=="NUTRIENT" and len(parts)==5:
                if parts[1] not in nutrient_indices:
                    raise RuntimeError("Unexpected native nutrient index")
                key=nutrient_indices[parts[1]]
                if key in nutrients: raise RuntimeError("Duplicate native nutrient")
                nutrients[key]=number(float(parts[2]))
                deviation=float(parts[3]); excess=number(float(parts[4]))
                if not math.isfinite(deviation): raise RuntimeError("Invalid native target deviation")
                if key in targets:
                    deviations[key]=deviation
                    water_target_comparison[key]["minimum_water_excess_mg_l"]=excess
            elif parts[0]=="TOTAL_SALT_G" and len(parts)==2:
                if total_salt is not None: raise RuntimeError("Duplicate native total mass")
                total_salt=number(float(parts[1]))
            elif parts[0]=="TANK" and len(parts)==6 and native_stock:
                _,t,used,total,conc,injection=parts
                if t not in tank_defs or t in tank_rows: raise RuntimeError("Unexpected native tank")
                tank_rows[t]=(number(float(used)),number(float(total)),number(float(conc)),number(float(injection)))
            elif parts[0]=="TANK_SALT" and len(parts)==5 and native_stock:
                _,t,name,grams,conc=parts
                if name not in ids or t not in tank_defs or name in salt_rows or (assignment is not None and assignment.get(name)!=t): raise RuntimeError("Unexpected native salt assignment")
                salt_rows[name]=(t,number(float(grams)),number(float(conc)))
            elif parts[0]=="CARRIER" and len(parts)==2 and native_stock:
                if carrier is not None: raise RuntimeError("Duplicate carrier volume")
                carrier=number(float(parts[1]))
            elif parts[0]=="EC" and len(parts)==2:
                m=re.fullmatch(r"EC=([0-9.eE+-]+) mS/cm",parts[1])
                if not m: raise RuntimeError("Invalid native EC output")
                ec=number(float(m.group(1)))
            else: raise RuntimeError("Unexpected native worker output")
        if set(masses)!=set(ids) or set(nutrients)!=set(ELEMENTS) or ec is None or total_salt is None or set(deviations)!=set(targets):
            raise RuntimeError("Incomplete native result")
        stock_plan=None
        if native_stock:
            expected_salts = set(ids) if assignment is not None else {name for name, mass in masses.items() if mass > 0}
            if set(tank_rows)!=set(tank_defs) or set(salt_rows)!=expected_salts or carrier is None:
                raise RuntimeError("Incomplete native stock output; rebuild Pascal worker")
            close=lambda a,b: math.isclose(a,b,rel_tol=1e-8,abs_tol=1e-7)
            report={}
            for t,(used,total,conc,injection) in tank_rows.items():
                cfg=tank_defs[t]
                salts=[{"id":name,"total_g":g,"stock_g_l":c} for name,(tank,g,c) in salt_rows.items() if tank==t]
                if not close(used,volume/cfg["factor"]) or used>cfg["capacity_l"]+1e-7 or not close(total,sum(x["total_g"] for x in salts)) or not close(conc,total/used) or not close(injection,1000/cfg["factor"]):
                    raise RuntimeError("Native stock volume or mass mismatch")
                if any(not close(x["total_g"],masses[x["id"]]*1000) or not close(x["stock_g_l"],x["total_g"]/used) for x in salts):
                    raise RuntimeError("Native stock salt mass mismatch")
                report[t]={**cfg,"stock_used_l":used,"combined_salt_g_l":conc,"fertilizers":salts,
                           "injection_l_per_m3_final":injection}
            if not close(carrier+sum(x["stock_used_l"] for x in report.values()),volume):
                raise RuntimeError("Native final volume mismatch")
            stock_plan={"carrier_water_l":carrier,"total_salt_g":total_salt,"tanks":report,
                        "basis":"finished stock volume; homogeneous fully dissolved stock; source water basis assumed; mixture and field delivery not verified"}
            if assignment is None:
                stock_plan["assignment_mode"]="optimize"
                stock_plan["basis"]="Compatibility screening and load balancing of native masses; solubility unverified"
        binary_sha=hashlib.sha256(exe.read_bytes()).hexdigest()
    dossier={"status":"native_result_requires_review","final_solution_l":volume,"delivery":"direct",
      "fertilizer_masses_kg":masses,"modeled_elements_mg_l":nutrients,
      "target_deviation_mg_l":deviations,
      "estimated_ec_ds_m":ec,"modeled_final_ph":None,"target_reference":f.get("targets_reference"),
      "crop_context":{k:f.get(k) for k in ("crop","system","substrate","growth_stage","production_environment")},
      "water_input_evidence":water_evidence,
      "water_target_comparison":water_target_comparison,
      "native_target_input_mg_l":{k:targets.get(k,0) for k in ELEMENTS},
      "unspecified_targets":missing_targets,
      "warnings":warnings+["HydroBuddy native result, not independently verified or approved for field use."]}
    cost = batch_cost(f, masses, volume)
    if cost is not None:
        dossier["cost_report"] = cost
    if stock_plan is not None:
        dossier["delivery"]="stock"
        dossier["stock_plan"]=stock_plan
        dossier["native_hydrobuddy_stock_delivery"]={"status": "native_mass_volume_plan_executed","binary_sha256":binary_sha,"field_use_approved":False}
        dossier["warnings"].append("Stock plan assumes same analyzed water basis and full dissolution; actual water volume and solubility must be checked separately.")
    # Direct representation of native output; no external reviewer or second solver.
    dossier["prescription"] = {"engine": "HydroBuddy Studio V4.2 native Pascal",
        "mode": "direct" if stock_plan is None else ("AB" if set(stock_plan["tanks"]) == {"A", "B"} else "multi_tank"),
        "final_solution_l": volume,
        "fertilizer_masses_kg": masses,
        "stock_plan": stock_plan}
    dossier["batch_id"]=request.get("batch_id")
    dossier["zone_id"]=request.get("zone_id")
    return {"status":"native_result_requires_review","backend":"HydroBuddy Studio V4.2 native Pascal",
      "binary_sha256":binary_sha,"field_use_approved":False,"final_prescription":False,
      "target_provenance":provenance,
      "result":{"stages":{"hydrobuddy_reference":{"status":"executed"},"nutrition_dossier":dossier}}}
# Stable legacy UI IDs mapped to the actual, preserved SQLite source rows.
SQLITE_YARA_PROFILES = {
    "YARA26-42":"GREENHOUSE-V5-2026-CUCUMBER-INERT",
    "YARA26-43":"GREENHOUSE-V5-2026-CUCUMBER-ORGANIC",
    "YARA26-44":"GREENHOUSE-V5-2026-CUCUMBER-SOIL",
    "YARA26-45":"GREENHOUSE-V5-2026-EGGPLANT-INERT",
    "YARA26-46":"GREENHOUSE-V5-2026-EGGPLANT-ORGANIC",
    "YARA26-47":"GREENHOUSE-V5-2026-EGGPLANT-SOIL",
    "YARA26-48":"YARA26-48",
    "YARA26-49":"YARA26-49",
    "YARA26-50":"YARA26-MELON-SOIL",
    "YARA26-51":"GREENHOUSE-V5-2026-PEPPER-INERT",
    "YARA26-52":"GREENHOUSE-V5-2026-PEPPER-ORGANIC",
    "YARA26-53":"GREENHOUSE-V5-2026-PEPPER-SOIL",
    "YARA26-54":"GREENHOUSE-V5-2026-TOMATO-INERT",
    "YARA26-55":"GREENHOUSE-V5-2026-TOMATO-ORGANIC",
    "YARA26-56":"GREENHOUSE-V5-2026-TOMATO-SOIL",
    "YARA26-67":"GREENHOUSE-V5-2026-LETTUCE-AQUA",
}
YARA_REQUIRED = ("NO3_N","NH4_N","P","K","Mg","Ca","S","Fe","Mn","Zn","B","Cu","Mo")
YARA_TRACE = {"Fe","Mn","Zn","B","Cu","Mo"}

def formula_rows():
    path = Path(__file__).resolve().parent / "data" / "AGRINESRO_FORMULA_BANK_UNIFIED_2026.sqlite"
    with closing(sqlite3.connect(path.as_uri() + "?mode=ro", uri=True)) as conn:
        conn.row_factory = sqlite3.Row
        rows = {row["formula_id"]:dict(row) for row in conn.execute("SELECT * FROM formulas")}
        blocked = {row[0] for row in conn.execute("SELECT formula_id FROM quality_flags WHERE issue NOT LIKE 'root_zone_%'")}
    return rows, blocked

def yara_conversion_input(row, prior, blocked):
    # Only the delivered nutrient solution column; never root_zone_json or stock recipes.
    if (row["source_id"] != "YARA-V5-2026" or row["formula_type"] != "nutrient_solution"
        or row["stage_en"] != "base" or row["formula_id"] in blocked):
        raise ValueError("Reference is not a checked base fertigation solution")
    crop = {"sweet_pepper":"bell_pepper"}.get(row["crop_en"],row["crop_en"])
    context = {"inert":("soilless_inert",{"perlite","rockwool"}),
               "organic":("soilless_organic",{"cocopeat","peat"}),
               "soil":("soil_fertigation",{"soil"}),
               "water":("hydroponic_open",{"DWC"})}
    system, substrates = context[row["substrate_en"]]
    if crop != prior.get("crop") or system not in prior.get("systems",[]) or not set(prior.get("substrates",[])).issubset(substrates):
        raise ValueError("SQLite and curated crop context disagree")
    raw=json.loads(row["nutrients_json"])
    old=prior["elemental_mg_l"]
    # Published Yara table schema: macroelements in mg/L and trace elements in ug/L.
    # Select the documented source unit here, but never calculate the converted value here.
    operations=[]
    for k in YARA_REQUIRED:
        if k not in old:
            raise ValueError("SQLite and curated target disagree: "+k)
        value=number(float(raw[k]["mg_or_ug_per_L"]))
        operations.append(("CONVERT",k,"ug/L" if k in YARA_TRACE else "mg/L",value,1.0))
    for k in ("Na","Cl","Si"):
        cell=raw.get(k,{}).get("mg_or_ug_per_L")
        if k in old and cell is not None:
            operations.append(("CONVERT",k,"mg/L",number(float(cell)),1.0))
    return operations

def yara_conversion_result(operations, results, prior):
    if len(results)!=len(operations):
        raise RuntimeError("Incomplete native formula conversion")
    old=prior["elemental_mg_l"]
    targets={}
    for operation, result in zip(operations,results):
        k=operation[1]
        if len(result)!=2 or result[0]!=k:
            raise RuntimeError("Native formula element identity mismatch")
        value=number(float(result[1]))
        if not math.isclose(value,number(old[k]),rel_tol=0,abs_tol=1e-9):
            raise ValueError("SQLite and curated target disagree: "+k)
        targets[k]=value
    return targets

def yara_sqlite_targets(row, prior, blocked):
    operations=yara_conversion_input(row,prior,blocked)
    return yara_conversion_result(operations,native_math(operations),prior)

def profiles():
    profiles=json.loads((BANKS/"science-tools/engines/agrinest_science/data/research_profiles.json").read_text(encoding="utf-8"))
    try:
        rows, blocked=formula_rows()
    except (OSError,sqlite3.Error) as exc:
        raise HTTPException(503,"Unified formula bank unavailable") from exc
    # Batch the whole bank through the compiled HydroBuddy binary in one call.
    # A malformed individual reference stays blocked; an unavailable binary fails closed.
    pending=[]; operations=[]
    for key,legacy in SQLITE_YARA_PROFILES.items():
        prior=profiles.get(legacy,{})
        try:
            row=rows[key]
            inputs=yara_conversion_input(row,prior,blocked)
            pending.append((key,legacy,prior,row,inputs))
            operations.extend(inputs)
        except (KeyError,ValueError,TypeError) as exc:
            profiles[legacy]={**prior,"source_only":True,"source_record_id":key,
                "bank_blocker":str(exc),"field_use_approved":False}
    try:
        converted=native_math(operations)
    except (OSError,RuntimeError,subprocess.SubprocessError,ValueError) as exc:
        raise HTTPException(503,"Native HydroBuddy formula conversion unavailable") from exc
    offset=0
    for key,legacy,prior,row,inputs in pending:
        results=converted[offset:offset+len(inputs)]
        offset+=len(inputs)
        try:
            targets=yara_conversion_result(inputs,results,prior)
            profiles[legacy]={**prior,"elemental_mg_l":targets,
                "source_record_id":key,"source_pdf_page":int(row["source_page"]),
                "bank_qa_status":row["qa_status"],"bank_origin":"sqlite_delivered_solution",
                "not_validated_for_crop_stage":True,"field_use_approved":False}
        except (KeyError,ValueError,TypeError) as exc:
            profiles[legacy]={**prior,"source_only":True,"source_record_id":key,
                "bank_blocker":str(exc),"field_use_approved":False}
    profiles.update(json.loads((Path(__file__).parent / "data" / "fao_zucchini_profiles.json").read_text(encoding="utf-8")))
    profiles.update(json.loads((Path(__file__).parent / "data" / "leafy_crop_research_profiles.json").read_text(encoding="utf-8")))
    return profiles
def eligible(row,crop,system,substrate,stage=None):
    if not (row.get("crop")==crop and system in row.get("systems",[]) and substrate in row.get("substrates",[]) and not row.get("source_only",False) and row.get("elemental_mg_l")):
        return False
    stages = row.get("stages") or ([row["growth_stage"]] if row.get("growth_stage") else [])
    return not stages or stage in stages

def profile_revision(row):
    return hashlib.sha256(json.dumps(row,sort_keys=True,ensure_ascii=False,separators=(",",":")).encode("utf-8")).hexdigest()

def profile_targets(row):
    return {k:{"value_mg_l":number(v)} for k,v in row["elemental_mg_l"].items() if k in ELEMENTS}

def validate_farmer_context(f):
    data=crops()
    crop,system,substrate,stage=(f.get(k) for k in ("crop","system","substrate","growth_stage"))
    if crop not in data["crops"] or stage not in data["crops"][crop]["stages"]:
        raise ValueError("Select a valid crop and growth stage")
    if system not in data["systems"] or substrate not in data["systems"][system]:
        raise ValueError("Substrate must match the selected production system")
    reference=f.get("targets_reference")
    if not isinstance(reference,str) or len(reference.strip())<6:
        raise ValueError("Document the source of nutrient targets")
    if f.get("production_environment") not in (None,"greenhouse","open_field","orchard"):
        raise ValueError("Invalid production environment")

def validate_formula_selection(request):
    selection=request.get("formula_selection")
    if selection is None:
        return {"origin":"manual","reference_verified":False}
    if not isinstance(selection,dict):
        raise ValueError("Invalid formula selection")
    f=request["formulation"]
    key=selection.get("profile_id")
    row=profiles().get(key,{})
    if selection.get("user_confirmed_context") is not True or not eligible(row,f.get("crop"),f.get("system"),f.get("substrate"),f.get("growth_stage")):
        raise ValueError("Selected formula does not match crop, system, substrate or stage")
    revision=profile_revision(row)
    if selection.get("revision_sha256")!=revision:
        raise ValueError("Formula revision changed; reload the reference")
    override=selection.get("override_reference")
    if override is not None:
        if not isinstance(override,str) or len(override.strip())<6 or f.get("targets_reference")!=override:
            raise ValueError("A documented expert override is required")
    elif f["targets"]!=profile_targets(row) or f.get("targets_reference")!=row["source"]:
        raise ValueError("Formula targets or source changed; reload or document an override")
    return {"origin":"expert_override" if override else "research_profile","reference_verified":not bool(override),
            "profile_id":key,"revision_sha256":revision,"stage_verified":bool(row.get("stages") or row.get("growth_stage")),
            "field_use_approved":False}

@router.get("/api/v1/crops")
def crops():
    return json.loads((Path(__file__).parent/"data/nutrition_crop_catalog.json").read_text(encoding="utf-8"))
@router.get("/api/v1/catalog")
def native_catalog():
    try: return catalog()
    except (OSError,ValueError,KeyError) as exc: raise HTTPException(503,"Native material bank unavailable") from exc
@router.get("/api/v1/nutrition/formula-options")
def options(crop:str,system:str,substrate:str,stage:str | None = None):
    return {"options":[{"id":k,"title":v["title"],"source":v["source"],
        "applicability":v.get("applicability"),"source_pdf_page":v.get("source_pdf_page"),
        "source_record_id":v.get("source_record_id"),"crop":v["crop"],
        "systems":v["systems"],"substrates":v["substrates"],
        "stages":v.get("stages") or ([v["growth_stage"]] if v.get("growth_stage") else []),
        "stage_verified":bool(v.get("stages") or v.get("growth_stage")),
        "selectable_for_research_draft":True} for k,v in profiles().items() if eligible(v,crop,system,substrate,stage)]}
class FormulaContext(TypedDict):
    profile_id: StrictStr
    crop: StrictStr
    system: StrictStr
    substrate: StrictStr
    user_confirmed_context: StrictBool
    stage: NotRequired[StrictStr | None]


class FormulaDraftRequest(TypedDict):
    data: FormulaContext


@router.post("/api/v1/research-profile/draft")
def draft(payload: FormulaDraftRequest):
    d=payload["data"]; row=profiles().get(d["profile_id"],{})
    if d.get("user_confirmed_context") is not True or not eligible(row,d["crop"],d["system"],d["substrate"],d.get("stage")):
        raise HTTPException(422,"Reference context not confirmed or not supported")
    return {"targets":profile_targets(row),
      "targets_reference":row["source"],"warning":row.get("warning"),"revision_sha256":profile_revision(row),
      "stage_verified":bool(row.get("stages") or row.get("growth_stage")),"field_use_approved":False}

@router.get("/api/v1/nutrition/reference-bank")
def reference_bank(crop: str | None = None):
    path = Path(__file__).resolve().parent / "data" / "AGRINESRO_FORMULA_BANK_UNIFIED_2026.sqlite"
    try:
        with closing(sqlite3.connect(path.as_uri() + "?mode=ro", uri=True)) as conn:
            conn.row_factory = sqlite3.Row
            query = "SELECT * FROM formulas"
            params = ()
            if crop is not None:
                query += " WHERE crop_en = ?"
                params = ("sweet_pepper" if crop == "bell_pepper" else crop,)
            rows = [dict(row) for row in conn.execute(query + " ORDER BY formula_id", params)]
            sources = [dict(row) for row in conn.execute("SELECT * FROM sources ORDER BY source_id")]
            # Keep published reference-only records separate from engine-selectable targets.
            # Owner SQLite crop names and native UI names are not always identical.
            aliases = {"sweet_pepper": "bell_pepper", "bell_pepper": "bell_pepper"}
            profile_crop = aliases.get(crop, crop)
            research = [
                {"profile_id": key, **value,
                 "selectable_for_research_draft": bool(value.get("elemental_mg_l")) and not value.get("source_only", False)}
                for key, value in profiles().items()
                if crop is None or value.get("crop") == profile_crop
            ]
            active = {p.get("source_record_id"):p for p in research
                      if p.get("bank_origin")=="sqlite_delivered_solution" and p["selectable_for_research_draft"]}
            source_by_id={r["source_id"]:r for r in sources}
            for row in rows:
                source=source_by_id[row["source_id"]]
                row["source_title"]=source.get("title_fa") or source.get("title_en")
                row["source_publisher"]=source.get("publisher")
                row["source_year"]=source.get("pub_year")
                row["source_url"]=source.get("url")
                p=active.get(row["formula_id"])
                row["selectable_for_research_draft"]=p is not None
                row["active_profile_id"]=p["profile_id"] if p else None
                if p:
                    row["selection_blocker"]=None
                elif row["formula_type"].startswith("soil_root_zone"):
                    row["selection_blocker"]="Root-zone target is not a delivered fertigation formula"
                elif row["source_id"]=="UF-IFAS-CV216":
                    row["selection_blocker"]="Total nitrogen needs a documented nitrate/ammonium split"
                else:
                    row["selection_blocker"]="Crop context or scientific validation not yet complete"
            return {"formulas": rows, "sources": sources, "research_profiles": research}
    except sqlite3.Error as exc:
        raise HTTPException(503, "Reference formula bank unavailable") from exc
