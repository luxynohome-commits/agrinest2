"""Four NPKTools-inspired review functions; native HydroBuddy remains the sole recipe solver.
Reference: NPKTools 1.0.0-preview.3, MIT, PpmExtensions, FertilizerBundleGenerator,
ConcentrateExtensions and SolubilityTable. See accompanying attribution.
"""
from copy import deepcopy
from fastapi import APIRouter, HTTPException
from native_bridge import ELEMENTS, STUDIO, dbf, field, number, water_panel, solve, runtime, native_math

router = APIRouter()
DBF_KEYS = dict(zip(ELEMENTS, ("N (NO3-)","N (NH4+)","P","K","MG","CA","S","FE","MN","ZN","B","CU","SI","MO","NA","CL")))
# NPKTools source values: g named salt/L of WATER at 20 C, not per L finished stock.
# Only exact chemical identity matches; commercial blends and unspecified hydrates excluded.
def materials(root):
    _,fields,rows=dbf(root/"substances_win.dbf")
    out={}
    for row in rows:
        name=field(row,fields,"NAME")
        if name in out: raise ValueError("Duplicate material identity")
        def n(key): return number(float(field(row,fields,key) or "0"))
        purity=n("PURITY")
        if not 0 < purity <= 1: raise ValueError("Invalid native purity: "+name)
        out[name]={"formula":field(row,fields,"FORMULA"),"liquid":n("ISLIQUID")!=0,
                   "purity":purity,"percent":{k:n(v) for k,v in DBF_KEYS.items()}}
    return out
def water_parts(request):
    mix=request["formulation"]["water_mix"]
    if mix.get("mode","fixed")!="fixed": raise ValueError("Fixed water fractions required")
    sources=mix["sources"]
    if not isinstance(sources,list) or not 1<=len(sources)<=32:
        raise ValueError("Invalid water source count")
    keys=[]; operation=["WATER_PARTS",len(sources)]
    for row in sources:
        key=row["id"]; fraction=number(row["fraction"])
        if not isinstance(key,str) or not key.strip():
            raise ValueError("Invalid water source identity")
        if key in keys: raise ValueError("Duplicate water source")
        keys.append(key)
        values,_=water_panel(request["lab_sources"][key])
        operation.extend((key,fraction,*[values.get(k,0) for k in ELEMENTS]))
    result,=native_math([operation])
    width=1+len(ELEMENTS)
    if len(result)!=len(keys)*width:
        raise RuntimeError("Incomplete native water contributions")
    out={}
    for index,key in enumerate(keys):
        row=result[index*width:(index+1)*width]
        if row[0]!=key: raise RuntimeError("Native water contribution identity mismatch")
        out[key]={k:number(float(v)) for k,v in zip(ELEMENTS,row[1:])}
    return out
def fertilizer_parts(weights_kg, bank, volume):
    """Transport DBF material composition and mass to the native fertilizer ledger."""
    operations=[]
    for name,weight in weights_kg.items():
        weight=number(weight)
        if name not in bank: raise ValueError("Unknown native material: "+name)
        salt=bank[name]
        if salt["liquid"]: raise ValueError("Liquid material requires verified mass basis")
        operations.append(("FERTILIZER_PART",name,weight,volume,number(salt["purity"]),
                           *[number(salt["percent"][k]) for k in ELEMENTS]))
    rows=native_math(operations)
    if len(rows)!=len(operations): raise RuntimeError("Incomplete native fertilizer contributions")
    parts={}
    for operation,row in zip(operations,rows):
        if len(row)!=1+len(ELEMENTS) or row[0]!=operation[1] or row[0] in parts:
            raise RuntimeError("Native fertilizer contribution identity mismatch")
        parts[row[0]]={k:number(float(v)) for k,v in zip(ELEMENTS,row[1:])}
    return parts

def ledger_totals(water, parts, targets, native=None):
    """Independent elemental mass balance and differences from compiled HydroBuddy."""
    operations=[]
    for k in ELEMENTS:
        goal=number(targets[k]["value_mg_l"]) if k in targets else "-"
        modeled=number(native[k]) if native is not None else "-"
        operations.append(("LEDGER_TOTAL",k,goal,modeled,len(water),len(parts),
                           *[v[k] for v in water.values()],*[v[k] for v in parts.values()]))
    rows=native_math(operations)
    if len(rows)!=len(ELEMENTS): raise RuntimeError("Incomplete native nutrient ledger")
    from math import isfinite
    def signed(value):
        if value=="-": return None
        v=float(value)
        if not isfinite(v): raise RuntimeError("Nonfinite native ledger difference")
        return v
    totals={}
    for k,row in zip(ELEMENTS,rows):
        if len(row)!=8 or row[0]!=k or row[7] not in ("-","0","1"):
            raise RuntimeError("Native nutrient ledger identity mismatch")
        if (row[4]=="-")!=(k not in targets) or (row[5]=="-")!=(k not in targets):
            raise RuntimeError("Missing native target comparison")
        if (row[6]=="-")!=(native is None) or (row[7]=="-")!=(native is None):
            raise RuntimeError("Missing native solver comparison")
        totals[k]={"water":number(float(row[1])),"fertilizer":number(float(row[2])),
                   "total":number(float(row[3])),
                   "water_excess":None if row[4]=="-" else number(float(row[4])),
                   "deviation":signed(row[5]),"native_difference":signed(row[6]),
                   "within_tolerance":None if row[7]=="-" else row[7]=="1"}
    return totals

def audit(request, weights_kg, root, native=None):
    volume=number(request["formulation"]["volume_l"])
    if volume<=0: raise ValueError("Positive volume required")
    if not isinstance(weights_kg,dict): raise ValueError("Weights must be a mapping")
    bank=materials(root); water=water_parts(request)
    parts=fertilizer_parts(weights_kg,bank,volume)
    target=request["formulation"]["targets"]
    if set(target)-set(ELEMENTS): raise ValueError("Unsupported target element")
    balance=ledger_totals(water,parts,target,native)
    totals={k:v["total"] for k,v in balance.items()}
    measured = {row["id"]: set(water_panel(request["lab_sources"][row["id"]])[0])
                for row in request["formulation"]["water_mix"]["sources"] if number(row["fraction"]) > 0}
    source_rows = []
    for k in ELEMENTS:
        goal = number(target[k]["value_mg_l"]) if k in target else None
        water_total = balance[k]["water"]
        unknown = sorted(source for source, keys in measured.items() if k not in keys)
        source_rows.append({
            "element": k, "target_mg_l": goal,
            "water_mg_l": water_total, "water_by_source_mg_l": {n:v[k] if n not in unknown else None for n,v in water.items()},
            "fertilizer_by_source_mg_l": {n:v[k] for n,v in parts.items()},
            "fertilizer_mg_l": balance[k]["fertilizer"],
            "total_mg_l": totals[k], "water_data_complete": not unknown,
            "missing_water_sources": unknown,
            "water_excess_mg_l": balance[k]["water_excess"],
            "water_excess_is_lower_bound": bool(unknown),
            "deviation_mg_l": balance[k]["deviation"] if not unknown else None,
        })
    # An excess in water cannot be removed by adding fertilizer. Report
    # the unavoidable minimum separately from additional fertilizer burden.
    nutrient_warnings = []
    for row in source_rows:
        goal = row["target_mg_l"]
        if goal is None:
            continue
        excess = row["water_excess_mg_l"]
        if excess > 1e-9:
            nutrient_warnings.append({
                "code": "WATER_ABOVE_TARGET",
                "element": row["element"], "unit": "mg/L",
                "target_mg_l": goal, "water_mg_l": row["water_mg_l"],
                "fertilizer_mg_l": row["fertilizer_mg_l"],
                "modeled_total_mg_l": row["total_mg_l"],
                "unavoidable_water_excess_mg_l": excess,
                "additional_fertilizer_mg_l": row["fertilizer_mg_l"],
                "lower_bound": not row["water_data_complete"],
                "message_fa": (
                    f'{row["element"]}: هدف {goal:.6g}، سهم آب {row["water_mg_l"]:.6g}، '
                    f'سهم کود {row["fertilizer_mg_l"]:.6g}، مقدار نهایی مدل {row["total_mg_l"]:.6g} mg/L؛ '
                    'مازاد آب با افزودن کود حذف نمی‌شود. کیفیت آب و منابع کود بررسی شوند.'
                    + (' داده آب ناقص است؛ مقدار آب حد پایین است.' if not row["water_data_complete"] else '')
                ),
            })
    return {"status":"arithmetic_review_only","nutrient_warnings":nutrient_warnings,"source_rows":source_rows,"water_sources_mg_l":water,"fertilizer_sources_mg_l":parts,
        "total_mg_l":totals,"target_deviation_mg_l":{k:balance[k]["deviation"] for k in target},
        "native_difference_mg_l":{k:balance[k]["native_difference"] for k in ELEMENTS} if native is not None else None,
        "native_comparison_within_0_05_mg_l":all(balance[k]["within_tolerance"] for k in ELEMENTS) if native is not None else None,
        "field_use_approved":False,"limitations":"Missing water measurements treated as zero; source_rows marks missing measurements and suppresses exact deviations for incomplete elements; calculation only, not a laboratory assay."}
def stock_delivery(stocks, volume):
    """Transport stock volumes, rates and weighed masses; return native delivery ledger."""
    if not isinstance(stocks,dict) or not stocks or len(stocks)>8 or set(stocks)-set("ABCDEFGH"):
        raise ValueError("Specify one to eight named stocks A through H")
    operation=["STOCK_DELIVERY",number(volume),len(stocks)]
    expected={}; reports={}
    for tank,row in stocks.items():
        stock_l=number(row["finished_stock_l"])
        rate=number(row["injection_l_per_m3_final"])
        weights=row["weights_kg"]
        if not isinstance(weights,dict): raise ValueError("Stock weights must be a mapping")
        operation.extend((tank,stock_l,rate,len(weights)))
        for name,kg in weights.items():
            if not isinstance(name,str) or not name: raise ValueError("Invalid stock material identity")
            operation.extend((name,number(kg)))
        expected[tank]=list(weights)
        reports[tank]={"finished_stock_l":stock_l,"injection_l_per_m3_final":rate}
    result,=native_math([operation])
    if not result: raise RuntimeError("Missing native stock delivery result")
    total_injected=number(float(result[0]))
    cursor=1
    def take():
        nonlocal cursor
        if cursor>=len(result): raise RuntimeError("Incomplete native stock delivery result")
        value=result[cursor]; cursor+=1
        return value
    def read_masses(names):
        if int(take())!=len(names): raise RuntimeError("Native stock material count mismatch")
        masses={}
        for name in names:
            if take()!=name: raise RuntimeError("Native stock material identity mismatch")
            masses[name]=number(float(take()))
        return masses
    for tank,names in expected.items():
        if take()!=tank: raise RuntimeError("Native stock tank identity mismatch")
        reports[tank]["injected_l"]=number(float(take()))
        reports[tank]["delivered_weights_kg"]=read_masses(names)
    material_order=list(dict.fromkeys(name for names in expected.values() for name in names))
    delivered=read_masses(material_order)
    if cursor!=len(result): raise RuntimeError("Unexpected native stock delivery result")
    return delivered,reports,total_injected

def independent_delivery(request, root, weights_kg=None, stocks=None, final_volume_l=None, same_water_basis=False):
    """Rebuild delivered nutrient mass without invoking the recipe solver.
    Rates are litres of finished stock per cubic metre of FINAL solution.
    Stock volume is measured finished stock, not water added to the tank.
    """
    q=deepcopy(request)
    volume=number(final_volume_l if final_volume_l is not None else q["formulation"]["volume_l"])
    if volume<=0: raise ValueError("Positive final volume required")
    q["formulation"]["volume_l"]=volume
    if (weights_kg is None)==(stocks is None):
        raise ValueError("Specify either direct weights or stock delivery")
    if stocks is None:
        result=audit(q,weights_kg,root)
        return {**result,"delivery_mode":"direct","delivered_weights_kg":weights_kg,"final_volume_l":volume}
    if same_water_basis is not True:
        raise ValueError("Confirm same analyzed water basis for carrier and stock; other water chemistry not modeled")
    delivered,reports,total_injected=stock_delivery(stocks,volume)
    result=audit(q,delivered,root)
    return {**result,"delivery_mode":"stock","delivered_weights_kg":delivered,
            "final_volume_l":volume,"injected_total_l":total_injected,"stocks":reports,
            "delivery_assumptions":"Homogeneous fully dissolved stock, same analyzed water basis, no modeled precipitation or volume displacement; arithmetic only."}

def tank_screen(weights_kg,tanks,root,working_l=None):
    if working_l is not None:
        working_l=number(working_l)
        if working_l<=0: raise ValueError("Positive working volume required")
    bank=materials(root)
    if not isinstance(tanks,dict) or not tanks or len(tanks)>8: raise ValueError("Specify one to eight tanks")
    if not isinstance(weights_kg,dict): raise ValueError("Final weights must be a mapping")
    expected={k:number(v) for k,v in weights_kg.items()}
    if set(expected)-set(bank): raise ValueError("Unknown material in final weights")
    assigned={k:[] for k in expected}
    results={}
    for name,t in tanks.items():
        if name not in tuple("ABCDEFGH"): raise ValueError("Invalid tank name")
        liters=number(t["water_l"]); temp=number(t["temperature_c"])
        if liters<=0: raise ValueError("Positive water volume required")
        if working_l is not None and liters >= working_l:
            raise ValueError("Concentrate water volume must be smaller than working solution volume")
        entries={}; warnings=[]; calcium=[]; phosphate=[]; sulfate=[]; screen_rows=[]
        unknown=[]; exceeded=[]; unsupported=[]
        for salt,mass in t["weights_kg"].items():
            mass=number(mass)
            if salt not in expected: raise ValueError("Tank contains material not in final weights")
            assigned[salt].append(mass)
            if not mass: continue
            m=bank[salt]
            c=m["percent"]
            limit=None; reference=None; reference_temp=None
            custom=t.get("limits",{}).get(salt)
            if custom is not None and not m["liquid"]:
                if not isinstance(custom.get("reference"),str) or not custom["reference"].strip() or number(custom["temperature_c"])!=temp:
                    raise ValueError("Documented material limit must match tank temperature")
                if custom.get("material_name")!=salt or custom.get("formula")!=m["formula"] or custom.get("basis")!="g_per_l_water":
                    raise ValueError("Documented limit must match material identity and water-volume basis")
                limit=number(custom["g_per_l_water"])
                if limit<=0: raise ValueError("Positive solubility limit required")
                reference=custom["reference"]; reference_temp=temp
            row,=native_math([("SCREEN",mass,liters,temp,m["purity"],m["formula"],
                              limit if limit is not None else "-",int(m["liquid"]),c["Ca"],c["P"],c["S"])])
            if len(row)!=5: raise RuntimeError("Incomplete native solubility result")
            load=number(float(row[0]))
            limit=None if row[1]=="-" else number(float(row[1]))
            percent=None if row[2]=="-" else number(float(row[2]))
            status,kind=row[3:]
            screen_rows.extend((status,kind,percent if percent is not None else '-'))
            if limit is not None and custom is None:
                reference="NPKTools SolubilityTable (imported reference, 20 C)"
                reference_temp=20
            if kind=="Ca": calcium.append(salt)
            if kind in ("P","PS"): phosphate.append(salt)
            if kind in ("S","PS"): sulfate.append(salt)
            if status=="unsupported_liquid": unsupported.append(salt)
            elif status=="missing_temperature_specific_data": unknown.append(salt)
            elif status=="exceeds_single_salt_limit": exceeded.append(salt)
            elif status!="within_single_salt_reference": raise RuntimeError("Unknown native solubility status")
            if status!="within_single_salt_reference": warnings.append(status+": "+salt)
            entries[salt]={"kg":mass,"formula":m["formula"],"purity":m["purity"],
                "g_per_l_water":load,"limit_g_per_l_water":limit,"temperature_c":temp,
                "reference_temperature_c":reference_temp,"reference":reference,
                "percent_of_limit":percent,
                "status":status}
        summary,=native_math([["SCREEN_TANK",liters,working_l if working_l is not None else "-",len(entries),*screen_rows]])
        if len(summary)!=8 or any(v not in ("0","1") for v in summary[4:]):
            raise RuntimeError("Incomplete native tank screening result")
        known_percent=number(float(summary[0]))
        minimum_water=number(float(summary[1]))
        max_dilution=None if summary[2]=="-" else number(float(summary[2]))
        status=summary[3]
        precipitation_risks=[]
        for flag,kind,sources in ((summary[4],"calcium_phosphate",phosphate),(summary[5],"calcium_sulfate",sulfate)):
            if flag=="1":
                precipitation_risks.append({"kind":kind,"calcium_sources":calcium,"anion_sources":sources})
        incompatible=summary[4]=="1" or summary[5]=="1"
        complete=summary[6]=="1"
        if incompatible:
            warnings.append("Separate the identified calcium and phosphate/sulfate sources in concentrated stock.")
        if summary[7]=="1":
            warnings.append("Known-salt additive loading index exceeds 100%; review water volume.")
        results[name]={"materials":entries,"warnings":warnings,"status":status,
            "water_l":liters,"temperature_c":temp,"missing_data_materials":unknown,
            "exceeded_materials":exceeded,"unsupported_materials":unsupported,
            "compatibility_warning":incompatible,"precipitation_risks":precipitation_risks,
            "mixture_verified":False,
            "known_salt_loading_percent":known_percent,
            "aggregate_loading_percent":known_percent if complete else None,
            "loading_data_complete":complete,
            "heuristic_minimum_water_l_known_salts":minimum_water,
            "heuristic_max_dilution_known_salts":max_dilution}
    operation=["SCREEN_ALL",len(expected),len(results)]
    for k,mass in expected.items():
        operation.extend((mass,len(assigned[k]),*assigned[k]))
    for row in results.values():
        dilution=row["heuristic_max_dilution_known_salts"]
        operation.extend((int(row["compatibility_warning"]),int(row["loading_data_complete"]),
                          dilution if dilution is not None else "-"))
    combined,=native_math([operation])
    if len(combined)!=3 or combined[0] not in ("0","1") or combined[2] not in ("0","1"):
        raise RuntimeError("Incomplete native combined screening result")
    return {
        "tanks": results,
        "has_precipitation_risk": combined[0]=="1",
        "max_dilution_ratio_known_salts": None if combined[1]=="-" else number(float(combined[1])),
        "dilution_data_complete": combined[2]=="1",
        "field_use_approved": False,
        "basis": "g/L of water; additive single-salt screening and composition incompatibility rules",
    }
def inventory_bundles(ids, stock):
    """Decode native candidate indices without generating combinations in Python."""
    row,=native_math([["INVENTORY_BUNDLES",len(ids),*[stock[k] for k in ids]]])
    if len(row)<2: raise RuntimeError("Incomplete native inventory search")
    limit,count=int(row[0]),int(row[1])
    if limit!=12 or not 0<=count<=limit: raise RuntimeError("Invalid native candidate count")
    cursor=2; bundles=[]
    for _ in range(count):
        if cursor>=len(row): raise RuntimeError("Incomplete native candidate")
        size=int(row[cursor]); cursor+=1
        indices=[int(v) for v in row[cursor:cursor+size]]; cursor+=size
        if not 1<=size<=len(ids) or len(indices)!=size or len(set(indices))!=size or any(not 0<=i<len(ids) for i in indices):
            raise RuntimeError("Invalid native candidate identity")
        bundles.append([ids[i] for i in indices])
    if cursor!=len(row): raise RuntimeError("Unexpected native candidate data")
    return limit,bundles

def inventory_check(subset, masses, stock, bounds, measured, seen):
    """Transport native solution masses and limits; decisions are made in Pascal."""
    if set(masses)!=set(subset): raise RuntimeError("Native candidate material identity mismatch")
    operation=["INVENTORY_CHECK",len(subset),len(bounds),len(seen)]
    for k in subset:
        operation.extend((k,number(masses[k]),stock[k]))
    for k,(lo,hi) in bounds.items():
        operation.extend((k,number(measured[k]),lo,hi))
    operation.extend(seen)
    row,=native_math([operation])
    if row in (["STOCK"],["DUPLICATE"]): return row[0],None
    if len(row)==2 and row[0]=="ACCEPT" and row[1]: return "ACCEPT",row[1]
    if len(row)>=2 and row[0]=="LIMITS":
        count=int(row[1]); violations={}
        if not 1<=count<=len(bounds) or len(row)!=2+4*count:
            raise RuntimeError("Incomplete native limit violations")
        for i in range(count):
            k,actual,lo,hi=row[2+4*i:6+4*i]
            if k not in bounds or k in violations: raise RuntimeError("Invalid native limit identity")
            violations[k]={"actual_mg_l":number(float(actual)),"min_mg_l":number(float(lo)),"max_mg_l":number(float(hi))}
        return "LIMITS",violations
    raise RuntimeError("Invalid native inventory decision")

def rank_variants(candidates, prices, currency, max_variants):
    """Return the native cost-ranked candidates; Python only marshals records."""
    operation=["INVENTORY_RANK",len(candidates),max_variants]
    for d in candidates:
        masses=d["fertilizer_masses_kg"]
        deviations=d["target_deviation_mg_l"]
        operation.extend((len(masses),len(deviations)))
        for k,v in masses.items():
            operation.extend((number(v),number(prices[k])))
        operation.extend(deviations.values())
    row,=native_math([operation])
    if not row: raise RuntimeError("Missing native ranking result")
    count=int(row[0])
    if count!=min(len(candidates),max_variants) or len(row)!=1+2*count:
        raise RuntimeError("Incomplete native ranking result")
    ranked=[]; seen=set()
    for i in range(count):
        index=int(row[1+2*i])
        if not 0<=index<len(candidates) or index in seen:
            raise RuntimeError("Invalid native ranking identity")
        seen.add(index)
        ranked.append({**candidates[index],"fertilizer_cost":number(float(row[2+2*i])),
                       "currency":currency,"within_supplied_limits":True})
    return ranked

def alternatives(request,stock_kg,max_variants,limits=None,prices=None,currency=None):
    if type(max_variants) is not int or not 1<=max_variants<=3: raise ValueError("Request 1 to 3 native variants")
    ids=[v["id"] for v in request["formulation"]["fertilizers"]]
    if not ids or len(ids)!=len(set(ids)) or set(ids)!=set(stock_kg): raise ValueError("Inventory must match unique selected materials")
    required=set(request["formulation"]["targets"])|{"NO3_N","NH4_N"}
    if not isinstance(limits,dict) or not required<=set(limits) or set(limits)-set(ELEMENTS):
        raise ValueError("Explicit limits required for each target and both nitrogen forms")
    bounds={}
    for k,v in limits.items():
        lo,hi=number(v["min_mg_l"]),number(v["max_mg_l"])
        if lo>hi: raise ValueError("Invalid element limits: "+k)
        bounds[k]=(lo,hi)
    if not isinstance(prices,dict) or set(prices)!=set(ids) or not isinstance(currency,str) or not currency.strip():
        raise ValueError("Provide price per kg for every selected material and one currency")
    prices={k:number(v) for k,v in prices.items()}
    stock={k:number(v) for k,v in stock_kg.items()}
    water_parts(request)
    for source in request["formulation"]["water_mix"]["sources"]:
        if number(source["fraction"])>0:
            measured,_=water_panel(request["lab_sources"][source["id"]])
            if set(bounds)-set(measured): raise ValueError("Unmeasured constrained water elements: "+source["id"])
    candidate_limit,bundles=inventory_bundles(ids,stock)
    results=[]; rejected=[]; seen=[]; searched=0
    for subset in bundles:
        searched+=1
        q=deepcopy(request)
        # Pricing ranks acceptable native solutions; it is not an input to the native direct solver.
        q["formulation"]["fertilizers"]=[{"id":v["id"]} for v in q["formulation"]["fertilizers"] if v["id"] in subset]
        q.pop("stock", None)
        q["formulation"].pop("price_context",None)
        for source in q["formulation"]["water_mix"]["sources"]:
            source.pop("price_per_m3",None)
        try: result=solve(q)
        except ValueError as exc:
            rejected.append({"materials":subset,"reason":str(exc)}); continue
        d=result["result"]["stages"]["nutrition_dossier"]
        masses=d["fertilizer_masses_kg"]
        decision,detail=inventory_check(subset,masses,stock,bounds,d["modeled_elements_mg_l"],seen)
        if decision=="STOCK":
            rejected.append({"materials":subset,"reason":"Insufficient stock"}); continue
        if decision=="LIMITS":
            rejected.append({"materials":subset,"reason":"Element or nitrogen form outside limits","violations":detail}); continue
        if decision=="DUPLICATE": continue
        seen.append(detail)
        results.append(d)
    ranked=rank_variants(results,prices,currency,max_variants)
    return {"variants":ranked,"rejected":rejected,"searched_bundles":searched,
            "candidate_limit":candidate_limit,
            "not_exhaustive":True,"field_use_approved":False,"ranking":"supplied element limits first, then fertilizer cost; no global optimum claimed"}
def handle(fn):
    try: return fn()
    except (ValueError,KeyError,TypeError) as exc: raise HTTPException(422,str(exc)) from None
    except (OSError,RuntimeError) as exc: raise HTTPException(503,str(exc)) from None
@router.post("/v1/nutrition/independent-review")
def review(payload:dict):
    return handle(lambda:independent_delivery(payload["request"],runtime()[0],payload.get("weights_kg"),payload.get("stocks"),payload.get("final_volume_l"),payload.get("same_water_basis",False)))
@router.post("/v1/nutrition/tank-screen")
def screen(payload:dict):
    return handle(lambda:tank_screen(payload["weights_kg"],payload["tanks"],runtime()[0],payload.get("working_l")))
@router.post("/v1/nutrition/inventory-variants")
def variants(payload:dict):
    return handle(lambda:alternatives(payload["request"],payload["stock_kg"],payload.get("max_variants",3),payload.get("element_limits"),payload.get("price_per_kg"),payload.get("currency")))
