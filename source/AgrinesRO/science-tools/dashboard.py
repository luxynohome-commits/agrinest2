"""Nutrition navigation and independent manual soil interpretation."""
from fastapi import APIRouter, HTTPException
from fastapi.responses import HTMLResponse
from soil_interpreter import diagnose_manual

router = APIRouter()
STYLE = """
:root{font-family:Tahoma,system-ui,sans-serif;background:#f0f5f2;color:#152d26;line-height:1.65}
*{box-sizing:border-box}body{margin:0}a{color:inherit}header{background:#123c32;color:white;padding:18px 5vw;display:flex;align-items:center;justify-content:space-between;gap:12px;flex-wrap:wrap}
.brand{font-weight:900;letter-spacing:1px;font-size:22px}nav{display:flex;gap:8px;flex-wrap:wrap}nav a{padding:8px 14px;border:1px solid #679a83;border-radius:8px;text-decoration:none}
main{max-width:1120px;margin:auto;padding:24px 16px 48px}h1,h2,h3{line-height:1.4;margin:0 0 12px}p{margin:6px 0 14px}
.hero{background:linear-gradient(120deg,#12483b,#24775a);color:white;border-radius:20px;padding:28px;margin-bottom:24px}
.tiles,.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,250px),1fr));gap:14px}
.tile,fieldset,.result{background:white;border:1px solid #c9dbd1;border-radius:15px;padding:18px;min-width:0}
.tile{display:flex;flex-direction:column;align-items:flex-start}.tile p{flex:1}.number{font-size:14px;color:#24775a;font-weight:bold}
button,.primary{display:inline-block;background:#17664d;color:white;border:1px solid #17664d;border-radius:9px;padding:10px 18px;font:inherit;font-weight:bold;cursor:pointer;text-decoration:none}
.secondary{background:white;color:#17664d}button:focus-visible,a:focus-visible,input:focus-visible,select:focus-visible{outline:3px solid #c28a34;outline-offset:2px}
button:disabled{opacity:.55;cursor:wait}.muted{color:#526b60;font-size:.9rem}.toolbar{display:flex;flex-wrap:wrap;gap:9px;margin:18px 0}
fieldset{margin:0 0 14px}legend{font-weight:bold;color:#17664d;padding:0 8px}label{display:grid;gap:5px;font-size:.9rem}
input,select{font:inherit;min-width:0;width:100%;padding:8px;border:1px solid #a6c2b3;background:white;border-radius:7px;color:inherit}input[type=number]{direction:ltr}
.measure{display:grid;grid-template-columns:minmax(90px,1fr) repeat(3,minmax(0,1fr));gap:10px;padding:12px 0;border-bottom:1px solid #e2ebe5;align-items:center}
.finding{padding:12px 14px;background:#f4f8f5;border-inline-start:5px solid #568a70;border-radius:8px;margin:9px 0;overflow-wrap:anywhere}
.finding[data-priority="1"]{border-color:#ad3d2c;background:#fff0eb}.finding[data-priority="2"]{border-color:#c28a34;background:#fff7e9}
#error{color:#982f27;white-space:pre-wrap}footer{margin-top:24px;color:#526b60;font-size:.85rem}
@media(max-width:600px){header{padding:14px}.hero{padding:20px}.measure{grid-template-columns:1fr 1fr}.measure strong{grid-column:1/-1}main{padding:14px 10px 30px}nav a{padding:7px 9px}}
@media print{header,form,.toolbar,footer{display:none}main{padding:0}.result{border:0}.finding{break-inside:avoid}}
"""
LANGUAGE_SCRIPT = "<script>\n(()=>{const dict={\"بخش‌ها\":\"Modules\",\"خانه\":\"Home\",\"تغذیه\":\"Nutrition\",\"آزمایش خاک\":\"Soil analysis\",\"مدیریت تغذیه گیاه\":\"Plant nutrition management\",\"ابزارهای مستقل برای بررسی داده‌ها و تصمیم‌گیری کشاورزی.\":\"Independent tools for agricultural data review and decision support.\",\"۰۱ · تغذیه\":\"01 · Nutrition\",\"محاسبه محلول غذایی\":\"Nutrient solution calculation\",\"هیدروبادی، فرمول غذایی، کودها و مخازن.\":\"HydroBuddy, nutrient formulas, fertilizers and stock tanks.\",\"باز کردن تغذیه\":\"Open nutrition\",\"۰۳ · خاک\":\"03 · Soil\",\"تفسیر آزمایش خاک\":\"Soil analysis interpretation\",\"ورود دستی، اولویت‌بندی مشکلات و گزارش مشاوره‌ای.\":\"Manual input, issue prioritization and advisory report.\",\"باز کردن آزمایش خاک\":\"Open soil analysis\",\"نسخه مهندسی؛ اعتبارسنجی میدانی تأیید نشده است. موتورهای خارجی به محیط اجرایی خود نیاز دارند.\":\"Engineering version; field validation is not confirmed. External engines require their own runtime.\",\"تفسیر مستقل آزمایش خاک\":\"Independent soil analysis\",\"اطلاعات برگه را دستی وارد کنید. فیلدهای خالی به‌عنوان داده ناموجود در نظر گرفته می‌شوند، نه صفر.\":\"Enter the laboratory report manually. Blank fields represent missing data, not zero.\",\"مشخصات نمونه\":\"Sample details\",\"محصول\":\"Crop\",\"مرحله رشد\":\"Growth stage\",\"مثلاً فلفل دلمه‌ای\":\"e.g. sweet pepper\",\"مثلاً باردهی\":\"e.g. fruiting\",\"مرجع تفسیر\":\"Interpretation reference\",\"نامشخص؛ بدون فرض کالیبراسیون\":\"Unknown; no calibration assumed\",\"مطالعه خاک‌های آهکی ایران (فسفر)\":\"Iranian calcareous soil study (phosphorus)\",\"فائو؛ خاک گلخانه مدیترانه‌ای\":\"FAO; Mediterranean greenhouse soil\",\"عمق شروع (cm)\":\"Depth from (cm)\",\"عمق پایان (cm)\":\"Depth to (cm)\",\"نتایج آزمایش\":\"Laboratory results\",\"روش استخراج را فقط در صورت درج در آزمایش انتخاب کنید. جذب اتمی و فلیم‌فتومتری روش استخراج نیستند.\":\"Select an extraction method only if it is specified in the report. Atomic absorption and flame photometry are not extraction methods.\",\"تفسیر آزمایش\":\"Interpret results\",\"پاک کردن فرم\":\"Clear form\",\"گزارش تشخیصی\":\"Diagnostic report\",\"تصمیم درباره عناصر غذایی\":\"Nutrient review\",\"اقدام‌های بعدی\":\"Next steps\",\"این گزارش مقدار کود یا تغییر هدف محلول غذایی تعیین نمی‌کند.\":\"This report does not determine fertilizer rates or changes to nutrient solution targets.\",\"چاپ / ذخیره PDF\":\"Print / save PDF\",\"ذخیره JSON\":\"Save JSON\",\"شوری\":\"Salinity\",\"کربن آلی\":\"Organic carbon\",\"نیتروژن کل\":\"Total nitrogen\",\"آهک معادل\":\"Calcium carbonate equivalent\",\"شن\":\"Sand\",\"رس\":\"Clay\",\"سیلت\":\"Silt\",\"فسفر\":\"Phosphorus\",\"پتاسیم\":\"Potassium\",\"کلسیم\":\"Calcium\",\"منیزیم\":\"Magnesium\",\"آهن\":\"Iron\",\"منگنز\":\"Manganese\",\"روی\":\"Zinc\",\"مس\":\"Copper\",\"بور\":\"Boron\",\"نیتروژن نیتراتی\":\"Nitrate nitrogen\",\"نیتروژن آمونیومی\":\"Ammonium nitrogen\",\"گوگرد\":\"Sulfur\",\"سدیم\":\"Sodium\",\"کلر\":\"Chloride\",\"مولیبدن\":\"Molybdenum\",\"نامشخص\":\"Unknown\",\"عصاره اشباع، ۲۵°C\":\"Saturated paste extract, 25°C\",\"عصاره اشباع\":\"Saturated paste extract\",\"کمبود\":\"Low\",\"مطلوب\":\"Adequate\",\"مازاد\":\"High\",\"شور\":\"Saline\",\"قلیایی\":\"Alkaline\",\"غیرآهکی\":\"Noncalcareous\",\"مقدار\":\"Value\",\"روش\":\"Method\",\"نظر آزمایشگاه\":\"Laboratory assessment\",\"مرجع علمی\":\"Scientific source\",\"هر دو حد عمق را وارد کنید.\":\"Enter both depth limits.\",\"حداقل یک نتیجه آزمایش وارد کنید.\":\"Enter at least one laboratory result.\",\"داده‌های ورودی نامعتبر است.\":\"Invalid input data.\",\"زبان\":\"Language\",\"۰۳ · SOIL DIAGNOSTICS\":\"03 · SOIL DIAGNOSTICS\"};\nconst p=new URLSearchParams(location.search),key='agrinesro.language';\nlet lang='fa';try{lang=p.get('ui_lang')||localStorage.getItem(key)||p.get('lang')||'fa'}catch(_){lang=p.get('ui_lang')||p.get('lang')||'fa'}\nconst nodes=[],attrs=[],title=document.title;const walker=document.createTreeWalker(document.body,NodeFilter.SHOW_TEXT);\nwhile(walker.nextNode()){const n=walker.currentNode;if(n.parentElement.closest('script,style,#report #summary,#findings,#nutrient-review,#next-steps'))continue;const v=n.nodeValue.trim();if(dict[v])nodes.push([n,n.nodeValue,v]);else if(v.includes(' (')){const k=v.split(' (')[0];if(dict[k])nodes.push([n,n.nodeValue,k])}}\nfor(const e of document.querySelectorAll('[placeholder],[aria-label]'))for(const a of ['placeholder','aria-label']){const k=e.getAttribute(a);if(dict[k])attrs.push([e,a,k])}\nfunction apply(next){if(!['fa','en'].includes(next))next='fa';lang=next;document.documentElement.lang=next;document.documentElement.dir=next==='fa'?'rtl':'ltr';document.title=next==='en'?title.replace(/^[^|]+/,v=>(dict[v.trim()]||v.trim())+' '):title;for(const [n,raw,k] of nodes)if(n.isConnected)n.nodeValue=next==='en'?raw.replace(k,dict[k]):raw;for(const [e,a,k] of attrs)e.setAttribute(a,next==='en'?dict[k]:k);document.getElementById('dashboard-language').value=next;try{localStorage.setItem(key,next)}catch(_){}const notice=document.getElementById('soil-language-notice');if(notice)notice.hidden=next!=='en';}\ndocument.getElementById('dashboard-language').addEventListener('change',e=>apply(e.target.value));window.addEventListener('agrinesro:language',e=>apply(e.detail));apply(lang);\n})();\n</script>"
NAV = """<header><span class="brand" dir="ltr">AGRINESRO</span><nav aria-label="بخش‌ها"><a href="/">خانه</a><a href="/nutrition/">تغذیه</a><a href="/soil">آزمایش خاک</a></nav><label>زبان<select id="dashboard-language" aria-label="زبان"><option value="fa">فارسی</option><option value="en">English</option></select></label></header>"""
def page(title, body):
    return HTMLResponse('<!doctype html><html lang="fa" dir="rtl"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>'+title+' | AgrinesRO</title><style>'+STYLE+'</style></head><body>'+NAV+'<main>'+body+'</main>'+LANGUAGE_SCRIPT+'</body></html>')

@router.get("/", response_class=HTMLResponse)
def dashboard():
    return page("خانه", """<section class="hero"><p dir="ltr" style="text-align:right">AGRINESRO / SCIENTIFIC WORKSPACE</p><h1>مدیریت تغذیه گیاه</h1><p>ابزارهای مستقل برای بررسی داده‌ها و تصمیم‌گیری کشاورزی.</p></section><section class="tiles"><article class="tile"><span class="number">۰۱ · تغذیه</span><h2>محاسبه محلول غذایی</h2><p>هیدروبادی، فرمول غذایی، کودها و مخازن.</p><a class="primary" href="/nutrition/">باز کردن تغذیه</a></article><article class="tile"><span class="number">۰۳ · خاک</span><h2>تفسیر آزمایش خاک</h2><p>ورود دستی، اولویت‌بندی مشکلات و گزارش مشاوره‌ای.</p><a class="primary" href="/soil">باز کردن آزمایش خاک</a></article></section><footer>نسخه مهندسی؛ اعتبارسنجی میدانی تأیید نشده است. موتورهای خارجی به محیط اجرایی خود نیاز دارند.</footer>""")

@router.post("/v1/soil/interpret")
def soil_interpret(payload: dict):
    try:
        return diagnose_manual(payload)
    except (ValueError, TypeError, KeyError, ArithmeticError) as exc:
        raise HTTPException(422, detail=str(exc)) from None

@router.get("/soil", response_class=HTMLResponse)
def soil_form():
    return page("آزمایش خاک", SOIL_HTML)

SOIL_HTML = """
<section class="hero"><p>۰۳ · SOIL DIAGNOSTICS</p><h1>تفسیر مستقل آزمایش خاک</h1><p>اطلاعات برگه را دستی وارد کنید. فیلدهای خالی به‌عنوان داده ناموجود در نظر گرفته می‌شوند، نه صفر.</p></section>
<form id="soil-form"><fieldset><legend>مشخصات نمونه</legend><div class="grid">
<label>محصول<input id="crop" placeholder="مثلاً فلفل دلمه‌ای"></label><label>مرحله رشد<input id="stage" placeholder="مثلاً باردهی"></label>
<label>مرجع تفسیر<select id="profile"><option value="">نامشخص؛ بدون فرض کالیبراسیون</option><option value="iran_calcareous_olsen">مطالعه خاک‌های آهکی ایران (فسفر)</option><option value="fao_mediterranean_greenhouse">فائو؛ خاک گلخانه مدیترانه‌ای</option></select></label>
<label>عمق شروع (cm)<input id="depth-start" type="number" min="0" step="any"></label><label>عمق پایان (cm)<input id="depth-end" type="number" min="0" step="any"></label></div></fieldset>
<fieldset><legend>نتایج آزمایش</legend><p class="muted">روش استخراج را فقط در صورت درج در آزمایش انتخاب کنید. جذب اتمی و فلیم‌فتومتری روش استخراج نیستند.</p><div id="measurements"></div></fieldset>
<div class="toolbar"><button id="submit" type="submit">تفسیر آزمایش</button><button type="reset" class="secondary">پاک کردن فرم</button></div><p id="error" role="alert"></p></form>
<section class="result" id="report" hidden aria-live="polite"><h2>گزارش تشخیصی</h2><p id="soil-language-notice" class="muted" hidden>Diagnostic narrative is currently available in Persian only; numerical data and scientific references are unchanged.</p><p id="summary"></p><div id="findings"></div><h3>تصمیم درباره عناصر غذایی</h3><div id="nutrient-review"></div><h3>اقدام‌های بعدی</h3><ol id="next-steps"></ol><p class="muted">این گزارش مقدار کود یا تغییر هدف محلول غذایی تعیین نمی‌کند.</p><div class="toolbar"><button type="button" id="print">چاپ / ذخیره PDF</button><button type="button" class="secondary" id="export">ذخیره JSON</button></div></section>
<script>
const properties=[["EC","شوری","dS/m",["saturated_paste_extract_25c"]],["pH","pH","pH",["saturated_paste_extract"]],["OC","کربن آلی","%",["walkley_black"]],["N_total","نیتروژن کل","%",["kjeldahl"]],["TNV","آهک معادل","%",["back_titration"]],["sand","شن","%",["hydrometer"]],["clay","رس","%",["hydrometer"]],["silt","سیلت","%",["hydrometer"]]];
const nutrients=[["P","فسفر",["olsen"]],["K","پتاسیم",["acetic_acid"]],["Ca","کلسیم",["acetic_acid"]],["Mg","منیزیم",["acetic_acid"]],["Fe","آهن",["dtpa"]],["Mn","منگنز",["dtpa"]],["Zn","روی",["dtpa"]],["Cu","مس",["dtpa"]],["B","بور",["hot_water"]],["NO3_N","نیتروژن نیتراتی",[]],["NH4_N","نیتروژن آمونیومی",[]],["S","گوگرد",[]],["Na","سدیم",[]],["Cl","کلر",[]],["Mo","مولیبدن",[]]].map(x=>[x[0],x[1],"mg/kg_dry_soil",x[2]]);
const fields=[...properties,...nutrients], labels={unknown:"نامشخص",saturated_paste_extract_25c:"عصاره اشباع، ۲۵°C",saturated_paste_extract:"عصاره اشباع",walkley_black:"Walkley–Black",kjeldahl:"Kjeldahl",back_titration:"Back titration",hydrometer:"Hydrometer",olsen:"Olsen",acetic_acid:"Acetic acid",dtpa:"DTPA",hot_water:"Hot water"};
const statuses=[["","نامشخص"],["low","کمبود"],["adequate","مطلوب"],["high","مازاد"],["saline","شور"],["alkaline","قلیایی"],["noncalcareous","غیرآهکی"]];
const el=id=>document.getElementById(id);
function make(tag,text){const n=document.createElement(tag);if(text!==undefined)n.textContent=text;return n}
function selector(id,choices){const n=make("select");n.id=id;for(const [v,t] of choices){const o=make("option",t);o.value=v;n.append(o)}return n}
function wrap(title,input){const n=make("label",title);n.append(input);return n}
for(const [key,name,unit,methods] of fields){const row=make("div");row.className="measure";row.append(make("strong",name+" ("+unit.replace("mg/kg_dry_soil","mg/kg")+")"));const value=make("input");value.type="number";value.min="0";value.step="any";value.id=key+"-value";row.append(wrap("مقدار",value),wrap("روش",selector(key+"-method",["unknown",...methods].map(x=>[x,labels[x]]))),wrap("نظر آزمایشگاه",selector(key+"-status",statuses)));el("measurements").append(row)}
let last=null, generation=0;
function clear(){generation++;last=null;el("report").hidden=true;el("error").textContent="";el("submit").disabled=false}
el("soil-form").addEventListener("reset",clear);
el("soil-form").addEventListener("input",clear);
el("soil-form").addEventListener("submit",async e=>{
 e.preventDefault();clear();const token=generation;el("submit").disabled=true;
 try{
 const data={measurements:{}};for(const key of ["crop","stage","profile"]){if(el(key).value.trim())data[key]=el(key).value.trim()}
 const a=el("depth-start").value,b=el("depth-end").value;if(a!==""||b!==""){if(a===""||b==="")throw Error("هر دو حد عمق را وارد کنید.");data.sample_depth_cm=[Number(a),Number(b)]}
 for(const [key,name,unit] of fields){const v=el(key+"-value").value;if(v==="")continue;data.measurements[key]={value:Number(v),unit,method:el(key+"-method").value};const st=el(key+"-status").value;if(st)data.measurements[key].lab_status=st}
 if(!Object.keys(data.measurements).length)throw Error("حداقل یک نتیجه آزمایش وارد کنید.");
 const res=await fetch("/v1/soil/interpret",{method:"POST",headers:{"Content-Type":"application/json"},body:JSON.stringify(data)});const payload=await res.json();if(token!==generation)return;if(!res.ok)throw Error(typeof payload.detail==="string"?payload.detail:"داده‌های ورودی نامعتبر است.");
 last=payload;el("summary").textContent=payload.summary_fa;el("findings").replaceChildren();
 for(const f of payload.findings){const box=make("article");box.className="finding";box.dataset.priority=f.priority;box.append(make("p",f.message_fa));if(f.source&&f.source.startsWith("https://")){const link=make("a","مرجع علمی");link.href=f.source;link.target="_blank";link.rel="noopener noreferrer";box.append(link)}el("findings").append(box)}
 el("nutrient-review").replaceChildren();
 for(const review of payload.nutrient_review){const box=make("article");box.className="finding";box.append(make("strong",review.name_fa),make("p",review.evidence_fa),make("p",review.action_fa),make("p",review.follow_up_fa));const link=make("a","مرجع علمی");link.href=review.source;link.target="_blank";link.rel="noopener noreferrer";box.append(link);el("nutrient-review").append(box)}
 el("next-steps").replaceChildren(...payload.next_steps_fa.map(step=>make("li",step)));
 el("report").hidden=false;el("report").scrollIntoView({behavior:"smooth"});
 }catch(err){if(token===generation)el("error").textContent=err.message}finally{if(token===generation)el("submit").disabled=false}
});
el("print").onclick=()=>window.print();
el("export").onclick=()=>{if(!last)return;const url=URL.createObjectURL(new Blob([JSON.stringify(last,null,2)],{type:"application/json"}));const a=make("a");a.href=url;a.download="soil-diagnosis.json";a.click();setTimeout(()=>URL.revokeObjectURL(url),1000)};
</script>
"""
