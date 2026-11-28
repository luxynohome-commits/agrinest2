"""Four NPKTools-inspired review functions; native HydroBuddy remains the sole recipe solver.
Reference: NPKTools 1.0.0-preview.3, MIT, PpmExtensions, FertilizerBundleGenerator,
ConcentrateExtensions and SolubilityTable. See accompanying attribution.
"""
from copy import deepcopy
from itertools import combinations, islice
from math import isclose
from fastapi import APIRouter, HTTPException
from native_bridge import ELEMENTS, STUDIO, dbf, field, number, water_panel, solve, runtime

router = APIRouter()
DBF_KEYS = dict(zip(ELEMENTS, ("N (NO3-)","N (NH4+)","P","K","MG","CA","S","FE","MN","ZN","B","CU","SI","MO","NA","CL")))
# NPKTools source values: g named salt/L of WATER at 20 C, not per L finished stock.
# Only exact chemical identity matches; commercial blends and unspecified hydrates excluded.
LIMITS_20 = {"KNO3":316, "Ca(NO3)2.4H2O":1290, "MgSO4.7H2O":710,
 "Mg(NO3)2.6H2O":420, "KH2PO4":226, "K2HPO4":1490, "NH4H2PO4":383,
 "Ca(H2PO4)2.H2O":18, "Na2B4O7.10H2O":51, "(NH4)H2PO4":383,
 "K2SO4":111, "(NH4)2SO4":754, "NH4NO3":1920, "NH4Cl":372, "KCl":344,
 "CO(NH2)2":1080, "H3BO3":49, "CuSO4.5H2O":320, "FeSO4.7H2O":256,
 "ZnSO4.H2O":350, "Na2MoO4.2H2O":840}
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
    out={}; total=0
    for row in mix["sources"]:
        key=row["id"]; fraction=number(row["fraction"]); total+=fraction
        if key in out: raise ValueError("Duplicate water source")
        values,_=water_panel(request["lab_sources"][key])
        out[key]={k:fraction*values.get(k,0) for k in ELEMENTS}
    if not isclose(total,1,abs_tol=1e-8): raise ValueError("Water fractions must sum to one")
    return out
def audit(request, weights_kg, root, native=None):
    volume=number(request["formulation"]["volume_l"])
    if volume<=0: raise ValueError("Positive volume required")
    if not isinstance(weights_kg,dict): raise ValueError("Weights must be a mapping")
    bank=materials(root); water=water_parts(request)
    parts={}
    for name,weight in weights_kg.items():
        weight=number(weight); salt=bank[name]
        if salt["liquid"]: raise ValueError("Liquid material requires verified mass basis")
        parts[name]={k:weight*1e6/volume*salt["purity"]*salt["percent"][k]/100 for k in ELEMENTS}
    totals={k:sum(v[k] for v in water.values())+sum(v[k] for v in parts.values()) for k in ELEMENTS}
    target=request["formulation"]["targets"]
    if set(target)-set(ELEMENTS): raise ValueError("Unsupported target element")
    measured = {row["id"]: set(water_panel(request["lab_sources"][row["id"]])[0])
                for row in request["formulation"]["water_mix"]["sources"] if number(row["fraction"]) > 0}
    source_rows = []
    for k in ELEMENTS:
        goal = number(target[k]["value_mg_l"]) if k in target else None
        water_total = sum(v[k] for v in water.values())
        unknown = sorted(source for source, keys in measured.items() if k not in keys)
        source_rows.append({
            "element": k, "target_mg_l": goal,
            "water_mg_l": water_total, "water_by_source_mg_l": {n:v[k] if n not in unknown else None for n,v in water.items()},
            "fertilizer_by_source_mg_l": {n:v[k] for n,v in parts.items()},
            "fertilizer_mg_l": sum(v[k] for v in parts.values()),
            "total_mg_l": totals[k], "water_data_complete": not unknown,
            "missing_water_sources": unknown,
            "water_excess_mg_l": max(0.0,water_total-goal) if goal is not None else None,
            "water_excess_is_lower_bound": bool(unknown),
            "deviation_mg_l": totals[k]-goal if goal is not None and not unknown else None,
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
        "total_mg_l":totals,"target_deviation_mg_l":{k:totals[k]-number(v["value_mg_l"]) for k,v in target.items()},
        "native_difference_mg_l":{k:totals[k]-native[k] for k in ELEMENTS} if native is not None else None,
        "native_comparison_within_0_05_mg_l":all(abs(totals[k]-native[k])<=.05 for k in ELEMENTS) if native is not None else None,
        "field_use_approved":False,"limitations":"Missing water measurements treated as zero; source_rows marks missing measurements and suppresses exact deviations for incomplete elements; calculation only, not a laboratory assay."}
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
    if not isinstance(stocks,dict) or not stocks or len(stocks)>8 or set(stocks)-set("ABCDEFGH"):
        raise ValueError("Specify one to eight named stocks A through H")
    delivered={}; reports={}; total_injected=0.0
    for tank,row in stocks.items():
        stock_l=number(row["finished_stock_l"])
        rate=number(row["injection_l_per_m3_final"])
        if stock_l<=0: raise ValueError("Positive finished stock volume required")
        injected=rate*volume/1000
        if injected>stock_l+1e-9: raise ValueError("Injection exceeds prepared stock: "+tank)
        total_injected+=injected
        fraction=injected/stock_l
        if not isinstance(row["weights_kg"],dict): raise ValueError("Stock weights must be a mapping")
        masses={name:number(kg)*fraction for name,kg in row["weights_kg"].items()}
        for name,kg in masses.items(): delivered[name]=delivered.get(name,0)+kg
        reports[tank]={"finished_stock_l":stock_l,"injection_l_per_m3_final":rate,
                       "injected_l":injected,"delivered_weights_kg":masses}
    if total_injected>volume+1e-9: raise ValueError("Total injection exceeds final volume")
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
    assigned={}
    results={}
    for name,t in tanks.items():
        if name not in tuple("ABCDEFGH"): raise ValueError("Invalid tank name")
        liters=number(t["water_l"]); temp=number(t["temperature_c"])
        if liters<=0: raise ValueError("Positive water volume required")
        if working_l is not None and liters >= working_l:
            raise ValueError("Concentrate water volume must be smaller than working solution volume")
        entries={}; warnings=[]; calcium=[]; phosphate=[]; sulfate=[]
        unknown=[]; exceeded=[]; unsupported=[]
        for salt,mass in t["weights_kg"].items():
            mass=number(mass)
            if salt not in expected: raise ValueError("Tank contains material not in final weights")
            assigned[salt]=assigned.get(salt,0)+mass
            if not mass: continue
            m=bank[salt]
            c=m["percent"]; load=mass*1000/liters
            # Match NPKTools FindPrecipitationRisks: a compound that already
            # contains both groups contributes to neither side of this rule.
            has_calcium = c["Ca"] > 0
            has_phosphate_or_sulfate = c["P"] > 0 or c["S"] > 0
            if has_calcium and not has_phosphate_or_sulfate:
                calcium.append(salt)
            elif not has_calcium and has_phosphate_or_sulfate:
                if c["P"] > 0:
                    phosphate.append(salt)
                if c["S"] > 0:
                    sulfate.append(salt)
            limit=None; reference=None; reference_temp=None
            custom=t.get("limits",{}).get(salt)
            if m["liquid"]:
                status="unsupported_liquid"
                unsupported.append(salt)
            else:
                if custom is not None:
                    if not isinstance(custom.get("reference"),str) or not custom["reference"].strip() or number(custom["temperature_c"])!=temp:
                        raise ValueError("Documented material limit must match tank temperature")
                    if custom.get("material_name")!=salt or custom.get("formula")!=m["formula"] or custom.get("basis")!="g_per_l_water":
                        raise ValueError("Documented limit must match material identity and water-volume basis")
                    limit=number(custom["g_per_l_water"])
                    if limit<=0: raise ValueError("Positive solubility limit required")
                    reference=custom["reference"]; reference_temp=temp
                elif temp==20 and m["purity"]==1 and m["formula"] in LIMITS_20:
                    limit=LIMITS_20[m["formula"]]
                    reference="NPKTools SolubilityTable (imported reference, 20 C)"
                    reference_temp=20
                if limit is None:
                    status="missing_temperature_specific_data"; unknown.append(salt)
                elif load>limit:
                    status="exceeds_single_salt_limit"; exceeded.append(salt)
                else:
                    status="within_single_salt_reference"
            if status!="within_single_salt_reference": warnings.append(status+": "+salt)
            entries[salt]={"kg":mass,"formula":m["formula"],"purity":m["purity"],
                "g_per_l_water":load,"limit_g_per_l_water":limit,"temperature_c":temp,
                "reference_temperature_c":reference_temp,"reference":reference,
                "percent_of_limit":100*load/limit if limit is not None else None,
                "status":status}
        precipitation_risks = [
            {"kind": kind, "calcium_sources": calcium, "anion_sources": sources}
            for kind, sources in (("calcium_phosphate", phosphate), ("calcium_sulfate", sulfate))
            if calcium and sources
        ]
        incompatible = bool(precipitation_risks)
        if incompatible:
            warnings.append("Separate the identified calcium and phosphate/sulfate sources in concentrated stock.")
        # NPKTools additive loading heuristic, not thermodynamic mixture saturation.
        known_load=sum(v["percent_of_limit"]/100 for v in entries.values() if v["percent_of_limit"] is not None)
        complete=not unknown and not unsupported
        minimum_water_l=liters*known_load
        if known_load>1:
            warnings.append("Known-salt additive loading index exceeds 100%; review water volume.")
        status=("requires_correction" if exceeded or incompatible or known_load>1 else
                "insufficient_data" if unknown or unsupported else "screening_only_mixture_not_verified")
        results[name]={"materials":entries,"warnings":warnings,"status":status,
            "water_l":liters,"temperature_c":temp,"missing_data_materials":unknown,
            "exceeded_materials":exceeded,"unsupported_materials":unsupported,
            "compatibility_warning":incompatible,"precipitation_risks":precipitation_risks,
            "mixture_verified":False,
            "known_salt_loading_percent":100*known_load,
            "aggregate_loading_percent":100*known_load if complete else None,
            "loading_data_complete":complete,
            "heuristic_minimum_water_l_known_salts":minimum_water_l,
            "heuristic_max_dilution_known_salts":working_l/minimum_water_l if working_l is not None and minimum_water_l>0 else None}
    if any(not isclose(assigned.get(k,0),v,abs_tol=1e-8,rel_tol=1e-8) for k,v in expected.items()):
        raise ValueError("Tank masses do not reconcile to final recipe")
    dilution_limits = [
        row["heuristic_max_dilution_known_salts"] for row in results.values()
        if row["heuristic_max_dilution_known_salts"] is not None
    ]
    return {
        "tanks": results,
        "has_precipitation_risk": any(row["compatibility_warning"] for row in results.values()),
        "max_dilution_ratio_known_salts": min(dilution_limits, default=None),
        "dilution_data_complete": all(row["loading_data_complete"] for row in results.values()),
        "field_use_approved": False,
        "basis": "g/L of water; additive single-salt screening and composition incompatibility rules",
    }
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
    ids=[k for k in ids if stock[k]>0]
    # Bound runtime independently from the number of variants requested.
    # Try one- and two-material exclusions without changing the native optimizer.
    def candidate_bundles():
        for excluded_count in range(min(2, len(ids) - 1) + 1):
            for excluded in combinations(ids, excluded_count):
                yield [name for name in ids if name not in excluded]

    candidate_limit = 12
    results=[]; rejected=[]; seen=set(); searched=0
    for subset in islice(candidate_bundles(), candidate_limit):
        if not subset: continue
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
        if set(masses)!=set(subset): raise RuntimeError("Native candidate material identity mismatch")
        if any(number(v)>stock[k]+1e-9 for k,v in masses.items()):
            rejected.append({"materials":subset,"reason":"Insufficient stock"}); continue
        measured=d["modeled_elements_mg_l"]
        violations={k:{"actual_mg_l":number(measured[k]),"min_mg_l":lo,"max_mg_l":hi}
                    for k,(lo,hi) in bounds.items() if not lo<=number(measured[k])<=hi}
        if violations:
            rejected.append({"materials":subset,"reason":"Element or nitrogen form outside limits","violations":violations}); continue
        sig=tuple(sorted((k,round(v,6)) for k,v in masses.items() if v>0))
        if sig in seen: continue
        seen.add(sig)
        d={**d,"fertilizer_cost":sum(v*prices[k] for k,v in masses.items()),"currency":currency,"within_supplied_limits":True}
        results.append(d)
    results.sort(key=lambda d:(d["fertilizer_cost"],sum(abs(v) for v in d["target_deviation_mg_l"].values())))
    return {"variants":results[:max_variants],"rejected":rejected,"searched_bundles":searched,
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
