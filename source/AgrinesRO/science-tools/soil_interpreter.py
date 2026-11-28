"""Standalone soil screening. Never converts soil mg/kg to solution mg/L."""
from math import isfinite

FAO = "https://www.fao.org/4/i3284e/i3284e.pdf#page=260"
IRAN = "https://pubmed.ncbi.nlm.nih.gov/37318653/"
# FAO 2013, printed p.244, table 11 and extraction discussion.
# Na entry is ambiguous as a desirable range; intentionally not interpreted.
RULES = {
    "Ca": ("acetic_acid", 1200, 5000),
    "Mg": ("acetic_acid", 60, 350),
    "K": ("acetic_acid", 120, 500),
    "P": ("olsen", 10, 40),
    "Fe": ("dtpa", 5, 150),
    "Mn": ("dtpa", 2, 80),
    "Zn": ("dtpa", 0.7, 2),
    "Cu": ("dtpa", 0.5, 2),
    "B": ("hot_water", 0.3, 1.5),
}
ELEMENTS = set(RULES) | {"N", "NO3_N", "NH4_N", "S", "Na", "Cl", "Mo"}

def numeric(value, name):
    if type(value) not in (int, float) or not isfinite(value) or value < 0:
        raise ValueError("Invalid nonnegative measurement: " + name)
    return float(value)

def interpret(request):
    required = {"profile", "crop", "stage", "sample_depth_cm", "measurements"}
    if not isinstance(request, dict) or set(request) != required:
        raise ValueError("Explicit profile, crop, stage, depth and measurements required")
    profile = request["profile"]
    if profile not in ("fao_mediterranean_greenhouse", "iran_calcareous_olsen"):
        raise ValueError("Unsupported calibration profile")
    for key in ("crop", "stage"):
        if not isinstance(request[key], str) or not request[key].strip():
            raise ValueError("Missing " + key)
    depth = request["sample_depth_cm"]
    if not isinstance(depth, list) or len(depth) != 2:
        raise ValueError("Sample depth requires start and end in cm")
    start, end = (numeric(x, "depth") for x in depth)
    if not start < end:
        raise ValueError("Invalid sample depth interval")
    values = request["measurements"]
    if not isinstance(values, dict) or not values or set(values) - ELEMENTS:
        raise ValueError("Explicit supported elemental measurements required")
    rows = []
    for element, measurement in values.items():
        if not isinstance(measurement, dict) or set(measurement) != {"value", "unit", "method"}:
            raise ValueError("Measurement requires value, unit and extraction method")
        value = numeric(measurement["value"], element)
        method, unit = measurement["method"], measurement["unit"]
        if not isinstance(method, str) or not method.strip() or not isinstance(unit, str):
            raise ValueError("Explicit extraction method and unit required")
        rule = RULES.get(element) if profile == "fao_mediterranean_greenhouse" else (
            ("olsen", 26, 45) if element == "P" else None)
        source = FAO if profile == "fao_mediterranean_greenhouse" else IRAN
        status = "not_interpreted"
        action = "no_adjustment_recommendation"
        reference_range = None
        environmental_warning = False
        if rule and method == rule[0] and unit == "mg/kg_dry_soil":
            lo, hi = rule[1:]
            reference_range = [lo, hi]
            status = "below_reference" if value < lo else ("above_reference" if value > hi else "within_reference")
            action = {"below_reference": "review_need_for_increase",
                      "within_reference": "review_maintenance",
                      "above_reference": "review_need_for_reduction"}[status]
            environmental_warning = profile == "iran_calcareous_olsen" and value >= 63
        rows.append({"element": element, "value": value, "unit": unit, "method": method,
                     "status": status, "reference_range_mg_kg": reference_range,
                     "source": source if reference_range is not None else None,
                     "advisory": action, "environmental_warning": environmental_warning,
                     "solution_adjustment_mg_l": None, "fertilizer_rate_kg_ha": None})
    return {"profile": profile, "crop": request["crop"], "stage": request["stage"],
            "sample_depth_cm": [start, end], "results": rows, "scope": "reference_screening_not_crop_specific_dose",
            "manual_transfer_only": True, "hydrobuddy_modified": False, "field_use_approved": False,
            "limitations": ["Select a profile applicable to the sampled soil and laboratory method.",
                            "FAO ranges are general greenhouse references, not crop-specific fertilizer calibration.",
                            "Iran phosphorus thresholds are a regional meta-analysis, not a greenhouse crop dose.",
                            "No numeric solution change without locally validated crop recommendation and water budget."]}


# Independent explanatory screening; manual values only, no HydroBuddy calls.
NRCS_EC = "https://www.nrcs.usda.gov/sites/default/files/2025-04/Field-Book-for-Describing-and-Sampling-Soils-v4.pdf"
SALINITY_GUIDE = "https://extension.usu.edu/irrigation/research/managing-saline-and-sodic-soils"
PROPERTIES = {"EC": "dS/m", "pH": "pH", "OC": "%", "N_total": "%", "TNV": "%",
              "sand": "%", "clay": "%", "silt": "%"}
NAMES = {"EC":"شوری", "pH":"پی‌اچ", "OC":"کربن آلی", "N_total":"نیتروژن کل",
         "TNV":"آهک معادل", "P":"فسفر", "K":"پتاسیم", "Fe":"آهن", "Mn":"منگنز",
         "Zn":"روی", "Cu":"مس", "B":"بور", "Ca":"کلسیم", "Mg":"منیزیم", "N":"نیتروژن",
         "NO3_N":"نیتروژن نیتراتی", "NH4_N":"نیتروژن آمونیومی", "S":"گوگرد", "Na":"سدیم",
         "Cl":"کلر", "Mo":"مولیبدن", "sand":"شن", "clay":"رس", "silt":"سیلت"}
LAB_LABELS = {"low":"کمبود", "high":"مازاد", "adequate":"مطلوب", "noncalcareous":"غیرآهکی",
              "saline":"شور", "alkaline":"قلیایی"}

def diagnose_manual(report):
    """Qualitative Persian explanation with explicit method and provenance gates.

    Missing metadata is allowed but flagged. No numeric fertilizer prescription.
    """
    if not isinstance(report, dict) or set(report) - {"measurements","crop","stage","sample_depth_cm","profile"}:
        raise ValueError("Invalid manual soil report")
    data = report.get("measurements")
    if not isinstance(data, dict) or not data or set(data) - (ELEMENTS | set(PROPERTIES)):
        raise ValueError("Invalid measurements")
    profile = report.get("profile")
    if profile not in (None, "fao_mediterranean_greenhouse", "iran_calcareous_olsen"):
        raise ValueError("Unsupported reference profile")
    rows = {}
    for key, row in data.items():
        if not isinstance(row, dict) or not {"value","unit","method"} <= set(row) or set(row) - {"value","unit","method","lab_status","instrument"}:
            raise ValueError("Measurement requires value, unit and method")
        v = numeric(row["value"], key)
        unit, method = row["unit"], row["method"]
        if not isinstance(unit,str) or not isinstance(method,str) or not method.strip():
            raise ValueError("Explicit unit and method required")
        expected = PROPERTIES.get(key, "mg/kg_dry_soil")
        if unit != expected:
            raise ValueError("Unsupported unit for " + key)
        if (unit == "%" and v > 100) or (key == "pH" and v > 14):
            raise ValueError("Value out of range for " + key)
        if row.get("lab_status") not in (None, *LAB_LABELS):
            raise ValueError("Unsupported laboratory label")
        rows[key] = dict(row, value=v)
    findings = []
    def add(priority, code, message, source=None):
        findings.append({"priority":priority,"code":code,"message_fa":message,"source":source})
    ec = rows.get("EC")
    if ec:
        if ec["method"] == "saturated_paste_extract_25c":
            v = ec["value"]
            label = "غیرشور" if v < 2 else "خیلی کم‌شور" if v < 4 else "کم‌شور" if v < 8 else "متوسط شور" if v < 16 else "شدیداً شور"
            add(1 if v >= 16 else 2 if v >= 4 else 4,"salinity",
                f"شوری عصاره اشباع {v:g} dS/m: {label}." +
                (" خطر تنش اسمزی و اختلال جذب آب؛ ابتدا عدد را تأیید و کیفیت آب، زهکشی و سدیم/کلر را بررسی کنید. افزایش عمومی کود توصیه نمی‌شود." if v >= 8 else ""), NRCS_EC)
            if v >= 4:
                add(2,"sodicity_unknown","شوری به‌تنهایی سدیمی بودن خاک را اثبات نمی‌کند؛ SAR یا ESP و ترکیب یون‌ها لازم است.", SALINITY_GUIDE)
        else:
            add(3,"ec_method","روش یا دمای سنجش EC برای طبقه‌بندی عصاره اشباع تأیید نشده است.")
    else:
        add(2,"ec_missing","شوری خاک گزارش نشده است.")
    if "pH" in rows:
        p = rows["pH"]["value"]
        add(4,"ph",f"pH برابر {p:g} است؛ " + ("بالاتر از خنثی است." if p > 7 else "پایین‌تر از خنثی است." if p < 7 else "خنثی است.") +
            " هدف مناسب به محصول و روش اندازه‌گیری بستگی دارد؛ از این عدد به تنهایی دوز اسید تعیین نمی‌شود.")
    if "TNV" in rows:
        t = rows["TNV"]
        if t["value"] >= 10 and t.get("lab_status") == "noncalcareous":
            add(2,"carbonate_label_conflict",f"آهک معادل {t['value']:g} درصد با برچسب غیرآهکی سازگار به نظر نمی‌رسد؛ واحد و طبقه‌بندی را از آزمایشگاه استعلام کنید.")
        if t["value"] >= 10:
            add(3,"carbonate_review","آهک معادل قابل توجه است؛ احتمال محدودیت دسترسی بعضی ریزمغذی‌ها را با روش استخراج معتبر و علائم گیاه بررسی کنید.")
    texture = {"sand","clay","silt"}
    if texture <= rows.keys():
        total = sum(rows[k]["value"] for k in texture)
        if abs(total-100)>1:
            add(2,"texture_sum","مجموع درصد شن، رس و سیلت با ۱۰۰ درصد سازگار نیست.")
        else:
            add(4,"texture_sum_ok","مجموع اجزای بافت خاک با ۱۰۰ درصد سازگار است؛ بافت در برنامه آبیاری و نمونه‌برداری لحاظ شود.")
    for key, row in rows.items():
        if key in PROPERTIES and key not in {"OC","N_total"}:
            continue
        name = NAMES[key]
        value, method = row["value"], row["method"]
        rule = RULES.get(key) if profile == "fao_mediterranean_greenhouse" else (
            ("olsen",26,45) if profile == "iran_calcareous_olsen" and key == "P" else None)
        if rule and method == rule[0]:
            lo, hi = rule[1:]
            status = "below" if value < lo else "above" if value > hi else "within"
            label = {"below":"پایین‌تر از بازه مرجع","above":"بالاتر از بازه مرجع","within":"در بازه مرجع"}[status]
            advice = {"below":"نیاز به افزایش فقط پس از بررسی محصول و شوری.", "above":"افزایش بی‌دلیل توصیه نمی‌شود؛ نیاز به کاهش بررسی شود.", "within":"تغذیه نگهدارنده متناسب با محصول بررسی شود."}[status]
            add(3 if status != "within" else 4,"nutrient_"+key,
                f"{name}: {value:g} mg/kg، {label} ({lo:g} تا {hi:g}). {advice}",
                FAO if profile == "fao_mediterranean_greenhouse" else IRAN)
            if key == "P" and profile == "iran_calcareous_olsen" and value >= 63:
                add(2,"phosphorus_environment","فسفر اولسن به آستانه خطر زیست‌محیطی گزارش‌شده در مطالعه ایران رسیده است؛ شرایط محل بررسی شود.",IRAN)
        else:
            label = LAB_LABELS.get(row.get("lab_status"))
            text = f"{name}: {value:g} {row['unit']}."
            if label:
                text += f" آزمایشگاه: {label}."
            if key == "N_total":
                text += " نیتروژن کل معادل نیتروژن قابل جذب نیست؛ برای توصیه مقدار، نیترات/آمونیوم و شرایط کشت لازم است."
            elif key == "OC":
                text += " وضعیت کربن آلی و سابقه افزودن مواد آلی بررسی شود؛ کود آلی شور نیز می‌تواند شوری را تشدید کند."
            else:
                text += " روش استخراج یا مرجع قابل انطباق تأیید نشده؛ برچسب آزمایشگاه مستقل تأیید نمی‌شود."
            add(3,"unverified_"+key,text)
    for key in ("crop","stage"):
        if not report.get(key):
            add(3,"missing_"+key,("نوع محصول" if key=="crop" else "مرحله رشد")+" مشخص نیست؛ توصیه اختصاصی ممکن نیست.")
        elif not isinstance(report[key],str):
            raise ValueError("Invalid crop or stage")
    depth = report.get("sample_depth_cm")
    if depth is None:
        add(3,"depth_missing","عمق نمونه‌برداری گزارش نشده؛ نمایندگی نمونه برای منطقه ریشه نامشخص است.")
    elif not isinstance(depth,list) or len(depth)!=2 or not numeric(depth[0],"depth") < numeric(depth[1],"depth"):
        raise ValueError("Invalid sample depth")
    findings.sort(key=lambda row:row["priority"])
    return {"findings":findings,"manual_transfer_only":True,"hydrobuddy_modified":False,
            "field_use_approved":False,"numeric_fertilizer_recommendation":None,
            "summary_fa": findings[0]["message_fa"] if findings else "اطلاعات کافی برای نتیجه وجود ندارد."}
