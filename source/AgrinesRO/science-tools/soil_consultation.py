"""Actionable, sample-driven soil consultation. Does not write nutrient targets."""
import json
from pathlib import Path
from soil_expert_report import BANK as EXPERT_BANK
A=json.loads(Path(__file__).with_name("soil_consultation_bank.json").read_text(encoding="utf-8"))
S=EXPERT_BANK["sources"]
LABEL={"low":"کمبود","high":"بیشبود","adequate":"مطلوب","borderline":"مرزی","adequate_or_higher":"در حد بحرانی یا بالاتر"}
def consultation(rows, table, ops, thresholds, metrics, report, plan, sections):
    by={x["key"]:x for x in table}; opmap={x["key"]:x for x in ops}
    def v(k,m=None):
        r=rows.get(k)
        return r["value"] if r and (m is None or r["method"]==m) else None
    def ref(key):return S.get(key,key)
    notes=[]; tasks=[]
    def task(code,when,title,evidence,do,avoid,check,source):
        tasks.append(dict(code=code,when=when,title_fa=title,evidence_fa=evidence,do_fa=do,avoid_fa=avoid,check_fa=check,source=ref(source)))
    ec=v("EC","saturated_paste_extract_25c");ph=v("pH","saturated_paste_extract");lime=v("TNV","back_titration");oc=v("OC","walkley_black");p=v("P","olsen")
    crop=metrics.get("expert_crop_salt_screen",{}); threshold=crop.get("threshold_ds_m")
    if ec is not None and (ec>=4 or (threshold is not None and ec>threshold)):
        task("salinity","فوری","اصلاح شوری، قبل از افزایش کود",f"ECe={ec:g} dS/m"+(f"؛ آستانه محصول {threshold:g}" if threshold is not None else "؛ محصول مشخص نشده"),"EC و یون‌های آب آبیاری را اندازه بگیرید؛ یکنواختی قطره‌چکان و نفوذ و خروج زه‌آب را کنترل کنید. اگر نفوذ و زهکشی مناسب و خطر آلودگی/سدیمی بودن بررسی شد، آبشویی کنترل‌شده با آب کم‌شور انجام دهید. اگر محصول در حال رشد است، رطوبت ریشه را یکنواخت نگه دارید و غلظت کود را متناسب با شوری بازبینی کنید.","آبشویی حجیم بدون زهکشی، افزودن گچ صرفاً بر اساس EC، کود پایه پرنمک و قطع کامل تغذیه گیاه در حال رشد.","پس از اصلاح و توزیع مجدد آب در خاک، ECe را در عمق نمونه و عمق زیر آن دوباره بسنجید؛ هدف متناسب با محصول و بدون افزایش ماندابی تعیین شود.","salinity")
    if lime is not None and lime>=10:
        task("carbonate","کوتاه‌مدت","مدیریت خاک آهکی و ریزوسفر",f"TNV={lime:g}٪"+(f"؛ pH={ph:g}" if ph is not None else ""),"قلیائیت و بی‌کربنات آب را تعیین کنید؛ در کمبود آهن تأییدشده از کلات مناسب خاک قلیایی مانند EDDHA استفاده کنید. در صورت نیاز اصلاح اسیدی، ابتدا آزمون ظرفیت بافری و تیتراسیون آب انجام دهید.","تجویز گوگرد یا اسید با دوز ثابت برای کل خاک و افزودن آهک به این نمونه؛ اسیدی‌کردن بی‌رویه.","pH آب و ریزوسفر، وضعیت برگ جوان و نتیجه آزمون بافت؛ pH کل خاک آهکی ممکن است سریع تغییر نکند.","ph")
    if oc is not None and oc<1:
        task("organic","بلندمدت","افزایش ماده آلی و نگهداری آب",f"OC={oc:g}٪؛ بافت {metrics.get('texture_usda') or 'نامشخص'}","کمپوست بالغ با آنالیز شوری، فسفر و فلزات انتخاب کنید؛ مواد آلی را در برنامه آماده‌سازی و پوشش خاک وارد کنید. در خاک سبک آبیاری و کوددهی را تقسیط کنید.","کود دامی تازه، کمپوست شور یا دوز بالا بدون آنالیز.","OC و EC خاک با روش ثابت، رطوبت دو عمق و عملکرد محصول در فصل بعد.","organic")
    if any(x["code"].startswith("metal_high_") for x in plan):
        task("contamination","فوری","بررسی ایمنی خاک و محصول","حد غربالگری آلاینده در داده موجود رد شده","پیش از آبشویی یا عرضه محصول خوراکی، متخصص آلودگی خاک و آزمایش تکمیلی بافت خوراکی تعیین تکلیف کند.","آبشویی یا تغییر pH بدون ارزیابی خطر انتقال آلاینده.","نمونه تأییدی، منشأ آلودگی و استاندارد قانونی محل.","https://ccme.ca/en/current-activities/canadian-environmental-quality-guidelines")
    for k,row in rows.items():
        if k not in EXPERT_BANK["nutrients"]:continue
        o=opmap.get(k);lab=row.get("lab_status");state=o["status"] if o else lab
        mode=o["mode"] if o else "laboratory_label"
        name=by[k]["name_fa"]
        conflict=bool(lab in LABEL and state in LABEL and lab!=state and (lab in {"low","high"} or state in {"low","high"}))
        if conflict:
            action_state="high" if "high" in {lab,state} else "low" if lab=="low" or state=="low" else state
            decision=LABEL.get(action_state,"نیاز تعیین نشده")
            if lab in {"low","high"} and state!=lab:decision+=" (نظر آزمایشگاه: "+LABEL[lab]+"؛ مرجع: "+LABEL[state]+")"
            else:decision+=" (اختلاف با نظر آزمایشگاه)"
        else:
            decision=LABEL.get(state,"نیاز تعیین نشده");action_state=state
        # For unknown extraction use conditional comparison only; no certainty implied.
        # Provenance and method uncertainty remain in structured audit data, not repeated in the farmer narrative.
        matched=[r for r in thresholds if r["key"]==k and r.get("status") and r["applicability"] in {"reference_applied","regional_screen","comparison_only"}]
        selected=next((r for r in thresholds if o and r["rule_id"]==o["selected_rule"]),None)
        ratio=None
        if selected:
            upper=next((b["max"] for b in selected.get("bands",[]) if b["status"]=="adequate" and b["max"] is not None),None)
            lower=next((b["max"] for b in selected.get("bands",[]) if b["status"]=="low" and b["max"] is not None),None)
            if upper and row["value"]>upper:ratio=f"{(row['value']/upper-1)*100:.1f} درصد بالاتر از سقف {upper:g} مرجع"
            elif lower and row["value"]<lower:ratio=f"{(1-row['value']/lower)*100:.1f} درصد پایین‌تر از حد {lower:g} مرجع"
        rule=A.get(k,{}).get(action_state)
        role,low,high,options=EXPERT_BANK["nutrients"][k]
        if rule:
            cause,impact,do,avoid,check=rule
        else:
            cause="از داده موجود علت محدودیت تغذیه‌ای قابل استنتاج نیست."
            impact=role+"؛ علائم کمبود احتمالی: "+low+"."
            do="تغذیه نگهدارنده را متناسب با محصول ادامه دهید؛ از افزایش تقویتی بدون دلیل خودداری کنید." if state in {"adequate","adequate_or_higher"} else "نیاز را با آزمون بافت و روش مناسب روشن کنید؛ گزینه در کمبود تأییدشده: "+options
            avoid="دوز تقویتی صرفاً به استناد یک عدد."
            check="روند رشد، وضعیت بافت و آزمایش هم‌روش."
        if k=="P" and p is not None and p>=63:
            impact+=f" مقدار اولسن {p:g} از آستانه ۶۳ گزارش‌شده در مطالعه خاک آهکی ایران عبور کرده است؛ این آستانه خطر محیطی است، نه سمیت گیاه."
        if k in {"Fe","Mn","Zn","Cu"} and ph is not None and ph>7.5:
            impact+=f" pH={ph:g} است؛ تفسیر کمبود یا مازاد باید اثر قلیائیت را لحاظ کند."
        if conflict and action_state=="low":do="در صورت مشاهده علائم یا تأیید نیاز در بافت، "+do
        if ec is not None and ec>=4 and action_state=="low":do+=" در خاک شور، اصلاح کمبود با افزایش کلی EC انجام نشود."
        unit="میلی‌گرم بر کیلوگرم خاک خشک" if row["unit"]=="mg/kg_dry_soil" else row["unit"]
        notes.append(dict(key=k,name_fa=name,value=row["value"],unit_fa=unit,diagnosis_fa=decision,lab_status_fa=LABEL.get(lab,"ثبت نشده"),conflict=conflict,reference_fa=o["ranges_fa"] if o else None,reference_title=selected["source_title"] if selected else None,reference_method=selected["method_required"] if selected else None,reference_mode=mode,margin_fa=ratio,cause_fa=cause,impact_fa=impact,do_fa=do,avoid_fa=avoid,check_fa=check,source=o["source"] if o else ref("fertility"),comparisons=[dict(title=r["source_title"],status_fa=r["status_fa"],source=r["source"]) for r in matched]))
    if any(n["conflict"] for n in notes):
        task("method","کوتاه‌مدت","تنظیم تغذیه عناصر دارای اختلاف تشخیص","برای بعضی عناصر، نظر آزمایشگاه و مرجع متفاوت است.","برای تصمیم نهایی مصرف کود اختصاصی این عناصر، نمونه برگ استاندارد محصول و روش استخراج آزمایشگاه را بررسی کنید.","مصرف تقویتی بدون نیاز گیاه.","رشد جدید و نتیجه آزمون بافت را بررسی کنید.","leaf")
    if ec is not None and ec>=4 and "salt_class" not in metrics:
        task("sodium","فوری","تفکیک شوری از سدیمی بودن","EC بالا؛ SAR/ESP معتبر برای تعیین طبقه موجود نیست.","Ca، Mg، Na محلول و SAR و در صورت نیاز CEC و ESP و نفوذ خاک را اندازه بگیرید.","گچ به علت شوری صرف یا آبشویی گسترده پیش از بررسی نفوذ.","اگر سدیمی بودن تأیید شد نیاز گچ از آزمون تخصصی و مشخصات عمق خاک تعیین شود.","sodicity")
    if not tasks:
        task("monitor","کوتاه‌مدت","پایش و تکمیل برنامه","داده موجود بررسی شد.","بر اساس تفسیر عناصر، مرحله رشد و کیفیت آب برنامه را بازبینی کنید.","افزایش بی‌دلیل کود.","آزمایش هم‌روش و پایش رشد.","fertility")
    tasks.sort(key=lambda x:{"فوری":0,"کوتاه‌مدت":1,"بلندمدت":2}[x["when"]])
    main=[]
    if ec is not None:main.append(f"شوری عصاره اشباع {ec:g} dS/m"+("؛ محدودیت مهم برای مدیریت ریشه" if ec>=4 else "؛ حساسیت محصول جداگانه بررسی شود"))
    if ph is not None:main.append(f"pH {ph:g}")
    if lime is not None:main.append(f"آهک معادل {lime:g} درصد")
    if oc is not None:main.append(f"کربن آلی {oc:g} درصد")
    if metrics.get("SAR_used") is not None:main.append(f"نسبت جذب سدیم (SAR) {metrics['SAR_used']:.2f}")
    if metrics.get("ESP_used_percent") is not None:main.append(f"سدیم تبادلی (ESP) {metrics['ESP_used_percent']:.2f} درصد")
    high=[x["name_fa"] for x in notes if "بیشبود" in x["diagnosis_fa"] or (x["conflict"] and x["lab_status_fa"]=="بیشبود")]
    low=[x["name_fa"] for x in notes if "کمبود" in x["diagnosis_fa"] or (x["conflict"] and x["lab_status_fa"]=="کمبود")]
    if high:main.append("مازاد یا هشدار مازاد: "+"، ".join(high))
    if low:main.append("کمبود یا احتمال کمبود: "+"، ".join(low))
    return dict(summary_fa="؛ ".join(main)+".",method_note_fa="با فرض صحت نمونه‌گیری و نتایج آزمایشگاهی و انطباق روش آزمون با حدود مرجع، تشخیص و توصیه‌های زیر ارائه می‌شود.",nutrients=notes,tasks=tasks,scope_fa="مقدار کود بر اساس محصول، مرحله رشد و کیفیت آب تعیین می‌شود.")
