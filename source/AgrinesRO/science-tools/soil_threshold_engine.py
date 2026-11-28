"""Machine-readable soil and irrigation reference classification, no fertilizer dosing."""
import json, math
from pathlib import Path
BANK=json.loads(Path(__file__).with_name("soil_threshold_bank.json").read_text(encoding="utf-8"))
LABEL={"low":"کمتر از حد بحرانی/مرجع","marginal":"مرزی","medium":"متوسط","adequate":"در بازه کفایت","at_or_above_critical":"در حد یا بالاتر از حد بحرانی کمبود (حد بالای کفایت تعیین نشده)","high":"بالا / بیشبود نسبت به مرجع","excessive":"بیشبود شدید نسبت به مرجع","environmental_risk":"بیشبود و عبور از آستانه خطر زیست‌محیطی","none":"بدون محدودیت در این راهنما","moderate":"محدودیت خفیف تا متوسط","severe":"محدودیت شدید","restriction":"دارای محدودیت","fresh":"شیرین","slightly_saline":"کمی شور تا مرزی","brackish":"لب‌شور","saline":"شور","very_saline":"بسیار شور","hyper_saline":"فوق شور"}
LABEL["very_low"]="خیلی پایین"
LABEL.update({"rsc_low":"پایین‌تر از حد هشدار RSC","rsc_marginal":"مرزی؛ نیازمند بررسی","rsc_high":"خطر بالای کربنات باقیمانده"})
def classify(value,bands):
    for b in bands:
        if b["max"] is None or value<b["max"] or (b["inclusive"] and value==b["max"]):return b["status"]
    raise ValueError("Invalid bands")
def band_text(bands):
    out=[];lower=None;prev_inclusive=False
    for b in bands:
        hi=b["max"]
        l="" if lower is None else ("بیشتر از " if prev_inclusive else "از ")+f"{lower:g}"
        h="" if hi is None else ("تا و شامل " if b["inclusive"] else "کمتر از ")+f"{hi:g}"
        out.append(" ".join(x for x in (l,h) if x)+" : "+LABEL[b["status"]])
        lower=hi;prev_inclusive=b["inclusive"]
    return "؛ ".join(out)
def method_match(given,expected):
    return given==expected or (given=="ammonium_acetate_1n" and expected=="ammonium_acetate")
def soil_thresholds(rows,report):
    output=[];crop=(report.get("crop") or "").strip().lower()
    cal=rows.get("TNV",{});calcareous=cal.get("method")=="back_titration" and cal.get("value",0)>0
    prof=report.get("profile")
    from soil_expert_report import texture_class
    tex=texture_class(*(rows[k]["value"] for k in ("sand","silt","clay"))) if all(k in rows and rows[k]["method"]=="hydrometer" for k in ("sand","silt","clay")) else None
    group=next((g for g,classes in BANK["texture_groups"].items() if tex in classes),None)
    for key,row in rows.items():
        rules=[r for r in BANK["soil_rules"] if r["key"]==key]
        if not rules:continue
        for r in rules:
            source=BANK["sources"][r["source"]]
            if r.get("texture_group") and r["texture_group"]!=group:continue
            method_ok=method_match(row["method"],r["method"]) and row["unit"]==r["unit"]
            scope=r["scope"]
            if scope=="greenhouse_reference": applicable=method_ok and prof=="fao_mediterranean_greenhouse"
            elif scope=="greenhouse_texture":applicable=method_ok and prof=="fao_mediterranean_greenhouse" and group is not None
            elif scope=="iran_calcareous":applicable=method_ok and (calcareous or prof=="iran_calcareous_olsen")
            elif scope=="iran_calcareous_maize":applicable=method_ok and calcareous and crop in {"maize","corn","ذرت"}
            elif scope=="iran_nw_dryland_wheat":applicable=False # region and rainfed condition not available; comparison only
            elif scope=="regional_screen":applicable=method_ok
            else:applicable=False
            status=classify(row["value"],r["bands"]) if method_ok else None
            conditional=classify(row["value"],r["bands"]) if row["method"]=="unknown" and row["unit"]==r["unit"] else None
            if not method_ok:
                # Conditional numeric comparison is intentionally not a diagnosis.
                applicability="method_unconfirmed"
            elif applicable:applicability="regional_screen" if scope=="regional_screen" else "reference_applied"
            else:applicability="comparison_only"
            output.append(dict(rule_id=r["id"],key=key,value=row["value"],unit=row["unit"],method_required=r["method"],method_reported=row["method"],scope=scope,applicability=applicability,status=status,status_fa=LABEL[status] if status else "روش منطبق نیست؛ طبقه‌بندی انجام نشد",bands=r["bands"],ranges_fa=band_text(r["bands"]),critical=r.get("critical"),environmental_threshold=r.get("environmental_threshold"),toxicity_threshold=r["toxicity_threshold"],conditional_status=conditional,conditional_status_fa=LABEL.get(conditional),interpretation_kind=r.get("interpretation_kind","nutrient_range"),toxicity_confirmed=False,source=source["url"],source_title=source["title"],source_location=source["location"],source_scope=source["scope"]))
    if "Na" in rows:
        row=rows["Na"];src=BANK["sources"]["fao_gh"]
        output.append(dict(rule_id="fao_gh_Na_unresolved",key="Na",value=row["value"],unit=row["unit"],method_required="acetic_acid",method_reported=row["method"],scope="greenhouse_reference",applicability="source_ambiguous",status=None,status_fa="ردیف منبع مبهم؛ غیرفعال",bands=[],ranges_fa="علامت چاپ‌شده >500؛ برای تشخیص یا افزودن سدیم استفاده نمی‌شود.",critical=None,environmental_threshold=None,toxicity_threshold=None,toxicity_confirmed=False,source=src["url"],source_title=src["title"],source_location=src["location"],source_scope=src["scope"]))
    return output

def sodium_report(rows,metrics):
    rule=BANK["sodicity"]; ec=rows.get("EC",{})
    e=ec.get("value") if ec.get("method")=="saturated_paste_extract_25c" else None
    sar=metrics.get("SAR_used");esp=metrics.get("ESP_used_percent")
    cls=metrics.get("salt_class","unknown")
    result=dict(classification=cls,ec=e,sar=sar,esp=esp,limits={"ECe":rule["ec"],"SAR":rule["sar"],"ESP":rule["esp"]},action_fa=rule["classification"][cls],source=BANK["sources"][rule["source"]]["url"],iran_evidence=[dict(note=x["note"],source=BANK["sources"][x["source"]]["url"]) for x in rule["iran_evidence"]],gypsum_dose=None)
    if cls=="unknown":result["missing_fa"]="SAR یا ESP معتبر و EC لازم است؛ از pH یا غلظت کل سدیم به تنهایی طبقه قطعی ساخته نمی‌شود."
    return result

def water_thresholds(report):
    if not isinstance(report,dict) or set(report)-{"measurements","irrigation"} or not isinstance(report.get("measurements"),dict):raise ValueError("Invalid independent irrigation water report")
    irrigation=report.get("irrigation")
    if irrigation not in (None,"surface","sprinkler","drip"):raise ValueError("Unknown irrigation type")
    units={"ECw":"dS/m","TDS":"mg/L","pH":"pH","B":"mg/L","NO3_N":"mg/L","Cl":"meq/L","Na":"meq/L","Ca":"meq/L","Mg":"meq/L","HCO3":"meq/L","CO3":"meq/L","SAR":"ratio"}
    vals={}
    for k,row in report["measurements"].items():
        if k not in units or not isinstance(row,dict) or row.get("unit")!=units[k] or type(row.get("value")) not in (int,float) or not math.isfinite(row["value"]) or row["value"]<0:raise ValueError("Invalid water measurement: "+k)
        if k=="pH" and row["value"]>14:raise ValueError("Invalid pH")
        vals[k]=row["value"]
    if not vals:raise ValueError("No water measurements")
    metrics={}
    if all(k in vals for k in ("Na","Ca","Mg")) and vals["Ca"]+vals["Mg"]>0:
        sar=vals["Na"]/math.sqrt((vals["Ca"]+vals["Mg"])/2);metrics["SAR_calculated"]=sar
        if "SAR" in vals and not math.isclose(vals["SAR"],sar,rel_tol=.03,abs_tol=.1):metrics["SAR_conflict"]=True;vals.pop("SAR")
        else:vals["SAR"]=sar
    if all(k in vals for k in ("CO3","HCO3","Ca","Mg")):metrics["RSC_meq_L"]=vals["CO3"]+vals["HCO3"]-vals["Ca"]-vals["Mg"]
    results=[]
    def add(k,value,unit,status,source,bands=None):
        results.append(dict(key=k,value=value,unit=unit,status=status,status_fa=LABEL.get(status,status),source=BANK["sources"][source]["url"],ranges_fa=band_text(bands) if bands else None))
    for r in BANK["water_rules"]:
        k=r["key"]
        if k in vals and (not r.get("irrigation") or r["irrigation"]==irrigation):
            add(k,vals[k],r["unit"],classify(vals[k],r["bands"]),r["source"],r["bands"])
    if "RSC_meq_L" in metrics:
        r= BANK["water_rsc"];value=metrics["RSC_meq_L"];add("RSC",value,r["unit"],classify(value,r["bands"]),r["source"],r["bands"])
    if "ECw" in vals:
        add("ECw_iran_historical",vals["ECw"],"dS/m",classify(vals["ECw"],BANK["water_iran_ec"]),"fao_water_iran",BANK["water_iran_ec"])
    if "pH" in vals:add("pH",vals["pH"],"pH","در بازه معمول" if 6.5<=vals["pH"]<=8.4 else "خارج از بازه معمول","fao_water")
    if "SAR" in vals and "ECw" in vals and vals["SAR"]<=40:
        for maxsar,good,bad in BANK["water_infiltration"]:
            if vals["SAR"]<=maxsar:
                ec=vals["ECw"];add("infiltration",ec,"dS/m","none" if ec>good else "severe" if ec<bad else "moderate","fao_water");metrics["infiltration_ec_limits"]=[bad,good];break
    return dict(results=results,metrics=metrics,manual_transfer_only=True,scope="irrigation_water_only",iran_lab_comparison=[dict(practice=x["practice"],source=BANK["sources"][x["source"]]["url"]) for x in BANK["iran_lab_comparison"]],limitations_fa=["حدود آب آبیاری بر عصاره خاک یا محلول غذایی اعمال نمی‌شود.","طبقه‌بندی ایران تاریخی است، نه تأیید انطباق قانونی امروز.","برای قطره‌ای و محصول حساس، حدود اختصاصی و خطر گرفتگی جداگانه بررسی شوند."])
