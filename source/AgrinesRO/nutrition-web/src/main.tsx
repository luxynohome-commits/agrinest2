import {useEffect, useRef, useState} from "react";
import type {FormEvent} from "react";
import {languages, LanguageProvider, useLanguage} from "./language";
import {createRoot} from "react-dom/client";
import {request} from "./api";
import type {Catalog, FormulaOption, Review, Targets, WaterEvidence} from "./api";
import "./style.css";

const systems: Record<string, string> = {
  hydroponic_open: "هیدروپونیک باز", hydroponic_closed: "هیدروپونیک بسته",
  soilless_inert: "بستر خنثی", soilless_organic: "بستر آلی", soil_fertigation: "کودآبیاری خاکی"
};
const substrateLabels: Record<string,string> = {
  soil:"خاک", cocopeat:"کوکوپیت", peat:"پیت", perlite:"پرلیت", rockwool:"پشم سنگ",
  DWC:"کشت در آب عمیق (DWC)", NFT:"لایه نازک محلول (NFT)", pumice:"پوکه", gravel:"شن",
  bark:"پوست درخت", aeroponics:"هواکشت"
};
const formulaStageLabels: Record<string,string> = {
  transplant:"نشاکاری", vegetative:"رشد رویشی", flowering:"گل‌دهی", fruit_set:"تشکیل میوه",
  fruit_fill:"پر شدن میوه", harvest:"برداشت", head_formation:"تشکیل سر"
};
function formulaContext(item: FormulaOption, catalog: Catalog, t: (label: string) => string): string {
  return [t(catalog.crops[item.crop]?.name_fa || item.crop),
    item.systems.map(id=>t(systems[id] || id)).join(" / "),
    item.substrates.map(id=>t(substrateLabels[id] || id)).join(" / "),
    item.stage_verified ? item.stages.map(id=>t(formulaStageLabels[id] || id)).join(" / ") :
      t("فرمول پایه؛ مرحله اختصاصی تأیید نشده")].join(" · ");
}
const targetNames = ["NO3_N", "NH4_N", "P", "K", "Ca", "Mg", "S", "Na", "Cl",
  "Fe", "Mn", "Zn", "Cu", "B", "Mo", "Si"];
const species = ["Ca", "Mg", "Na", "K", "Cl", "HCO3", "CO3", "NO3", "NO3-N",
  "NH4", "NH4-N", "SO4", "SO4-S", "PO4", "PO4-P", "P", "Fe", "Mn", "Zn", "Cu", "B", "Mo", "Si", "S", "NO3_N", "NH4_N"];
const sulfurSpeciesLabels: Record<string, string> = {
  SO4: "SO₄ — سولفات، بر مبنای جرم یون",
  "SO4-S": "SO₄-S — گوگرد سولفاتی، بر مبنای جرم S",
  S: "S — گوگرد، بر مبنای جرم S"
};
const tankNames = ["A", "B", "C", "D", "E", "F", "G", "H"];
const stageLabels: Record<string, string> = {hydrobuddy_reference: "HydroBuddy", nutrition_dossier: "نسخه محاسبه‌شده"};

function WaterFields({id, title}: {id: string; title: string}) {
  const {t} = useLanguage();
  const [rows, setRows] = useState([0]);
  const next = useRef(1);
  const [ecBasis, setEcBasis] = useState("unknown");
  return <fieldset>
    <legend>{title}</legend>
    <div className="grid">
      <label>{t("مرجع برگه آزمایش")}<input name={id + "-ref"} required /></label>
      <label>{t("شناسه گزارش")}<input name={id + "-report"} required /></label>
      <label>{t("pH (اگر گزارش شده)")}<input name={id + "-ph"} type="number" min="0" max="14" step="any" /></label>
      <label>{t("دمای آب °C (اگر گزارش شده)")}<input name={id + "-temp"} type="number" min="0" max="60" step="any" /></label>
      <label>{t("EC آب")}<input name={id + "-ec"} type="number" min="0" step="any" /></label>
      <label>{t("واحد EC")}<select name={id + "-ec-unit"}><option>dS/m</option><option>mS/cm</option><option>µS/cm</option><option>mS/m</option></select></label>
      <label>{t("مبنای دمایی EC")}<select name={id + "-ec-basis"} value={ecBasis} onChange={e => setEcBasis(e.target.value)}>
        <option value="unknown">{t("در برگه مشخص نشده")}</option><option value="at_25c">{t("گزارش‌شده در ۲۵ °C")}</option><option value="raw">{t("خام در دمای اندازه‌گیری")}</option>
      </select></label>
      {ecBasis === "raw" && <>
        <label>{t("ضریب خطی جبران دستگاه (%/°C)")}<input name={id + "-ec-coeff"} type="number" min="0" step="any" /></label>
        <label>{t("مرجع ضریب و دامنهٔ معتبر آن")}<input name={id + "-ec-coeff-ref"} /></label>
      </>}
      <label>{t("چگالی آب kg/L (اختیاری)")}<input name={id + "-density"} type="number" min="0.000001" step="any" />
        <span className="hint">{t("برای ppm بر مبنای mg/kg؛ در صورت خالی بودن، موتور تقریب ۱ kg/L را با هشدار به کار می‌برد.")}</span>
      </label>
      <label>{t("قلیائیت mg/L بر حسب CaCO₃")}<input name={id + "-alk"} type="number" min="0" step="any" />
        <span className="hint">{t("اگر HCO₃ یا CO₃ را در جدول وارد می‌کنید، این خانه را خالی بگذارید.")}</span>
      </label>
    </div>
    <p className="hint">{t("برای گوگرد، شکل نوشته‌شده روی برگه را انتخاب کنید. مقدار SO₄ به S تبدیل می‌شود. مقدار جرمی SO₄-S یا S مستقیماً بر مبنای S خوانده می‌شود. برای یک نمونه فقط یکی را وارد کنید.")}</p>
    {rows.map(row => <div className="reading" key={row} data-reading={id}>
      <label>{t("گونه شیمیایی")}<select data-species defaultValue="" required>
        <option value="" disabled>{t("انتخاب")}</option>
        {species.map(s => <option key={s} value={s}>{t(sulfurSpeciesLabels[s] ?? s)}</option>)}
      </select></label>
      <label>{t("غلظت")}<input data-value type="number" min="0" step="any" required /></label>
      <label>{t("واحد")}<select data-unit><option>mg/L</option><option>ppm</option><option>µmol/L</option><option>mmol/L</option><option>meq/L</option><option>ug/L</option></select></label>
      <label>{t("روش آزمایش (در صورت درج در برگه)")}<input data-method /></label>
      <button type="button" className="secondary" disabled={rows.length === 1}
        onClick={() => setRows(items => items.filter(i => i !== row))}>{t("حذف")}</button>
    </div>)}
    <button type="button" className="secondary" disabled={rows.length >= 22}
      onClick={() => { const id = next.current++; setRows(items => [...items, id]); }}>{t("افزودن اندازه‌گیری")}</button>
    <label className="check"><input type="checkbox" name={id + "-confirmed"} required /> {t("اعداد را با برگه آزمایش تطبیق دادم")}</label>
  </fieldset>;
}

function readWater(form: HTMLFormElement, data: FormData, id: string) {
  for (const name of ["-ph", "-temp"]) {
    const field = form.elements.namedItem(id + name) as HTMLInputElement;
    if (!field.checkValidity()) throw new Error("pH و دمای آب را در محدوده مجاز وارد کنید.");
  }
  const observations = Array.from(form.querySelectorAll<HTMLElement>(`[data-reading="${id}"]`),
    row => ({
      analyte: row.querySelector<HTMLSelectElement>("[data-species]")!.value,
      value: row.querySelector<HTMLInputElement>("[data-value]")!.valueAsNumber,
      unit: row.querySelector<HTMLSelectElement>("[data-unit]")!.value,
      ...(row.querySelector<HTMLInputElement>("[data-method]")?.value.trim() ? {method: row.querySelector<HTMLInputElement>("[data-method]")!.value.trim()} : {})
    }));
  const ph = data.get(id + "-ph");
  if (typeof ph === "string" && ph !== "") observations.push({analyte: "pH", value: Number(ph), unit: "unitless"});
  const ec = data.get(id + "-ec");
  const coefficient = data.get(id + "-ec-coeff");
  const coefficientRef = String(data.get(id + "-ec-coeff-ref") ?? "").trim();
  const ecBasis = String(data.get(id + "-ec-basis") ?? "unknown");
  if (ec && ecBasis === "raw" && (Boolean(coefficient) !== Boolean(coefficientRef)))
    throw new Error("ضریب جبران EC و مرجع آن را با هم وارد کنید.");
  if (ec) {
    const conductivity = {analyte: "EC", value: Number(ec), unit: String(data.get(id + "-ec-unit") || "dS/m"),
      temperature_basis: ecBasis,
      ...(ecBasis === "raw" && coefficient ? {linear_coefficient_pct_per_c: Number(coefficient), coefficient_reference: coefficientRef} : {})};
    observations.push(conductivity);
  }
  const alk = data.get(id + "-alk");
  const density = data.get(id + "-density");
  const temperature = data.get(id + "-temp");
  return {
    sample_type: "water", human_confirmed: data.has(id + "-confirmed"), observations,
    lab_reference: data.get(id + "-ref"), report_id: data.get(id + "-report"),
    ...(typeof temperature === "string" && temperature !== "" ? {temperature_c: Number(temperature)} : {}),
    ...(alk ? {alkalinity_mg_l_as_caco3: Number(alk)} : {}),
    ...(density ? {density_kg_l: Number(density)} : {})
  };
}

function WaterReport({evidence}: {evidence:WaterEvidence}) {
  const {t} = useLanguage();
  return <details open><summary>{t("گزارش ورودی آب به موتور")}</summary>
    {evidence.sources.map(source=><div key={source.id}><bdi>{source.id}: {(source.fraction*100).toFixed(2)}%</bdi>
      {source.conductivity && <p>{t("EC گزارش‌شده")} <bdi>{source.conductivity.reported_ds_m}</bdi> dS/m
        {" · "}{t("دمای اندازه‌گیری")} <bdi>{source.conductivity.measurement_temperature_c ?? t("نامشخص")}</bdi> °C
        {" · "}{t("EC در ۲۵ °C")} <bdi>{source.conductivity.ec_25c_ds_m?.toPrecision(5) ?? t("نامعین")}</bdi> dS/m
        {source.conductivity.status === "linear_correction" && t(" · برآورد با ضریب خطی مستند")}
        {source.conductivity.status === "reported_at_25c" && t(" · جبران‌شده در گزارش")}
        {source.conductivity.status === "missing_correction_inputs" && t(" · دما یا ضریب مستند لازم است")}
        {source.conductivity.status === "basis_unknown" && t(" · مبنای دمایی گزارش نامشخص است")}</p>}
      <p>{t("عناصر گزارش‌نشده:")} <bdi>{source.unreported_elements.join(", ") || "—"}</bdi></p></div>)}
    <table><thead><tr><th>{t("عنصر")}</th><th>{t("ورودی مخلوط mg/L")}</th></tr></thead><tbody>
    {Object.entries(evidence.native_water_input_mg_l).map(([id,v])=><tr key={id}><td><bdi>{id}</bdi></td><td><bdi>{v.toPrecision(5)}</bdi></td></tr>)}
    </tbody></table>
    {evidence.requires_missing_confirmation && <p className="notice">{t("صفرهای مربوط به مقادیر گزارش‌نشده فرض محاسباتی‌اند، نه نتیجه آزمایش.")}</p>}
    <p className="hint">{t("pH، EC و قلیائیت به عنوان مستند ورودی نگه داشته می‌شوند؛ از این گزارش pH نهایی یا مقدار اسید استنباط نشود.")}</p>
  </details>;
}

function Result({review, catalog}: {review: Review; catalog?: Catalog}) {
  const {t} = useLanguage();
  const stages = review.result.stages;
  const data = stages.nutrition_dossier;
  function download() {
    const url = URL.createObjectURL(new Blob([JSON.stringify(review, null, 2)], {type: "application/json"}));
    const anchor = document.createElement("a");
    anchor.href = url;
    anchor.download = "agrinesro-nutrition-review.json";
    anchor.click();
    setTimeout(() => URL.revokeObjectURL(url), 0);
  }
  return <section className="result" aria-live="polite">
    <h2>{t("دستور کودی HydroBuddy")}</h2>
    <p className="notice">{["engineering_dossier_requires_review","native_result_requires_review"].includes(data?.status)
      ? t("مقادیر زیر مستقیماً از HydroBuddy آمده‌اند؛ اعتبارسنجی میدانی و سازگاری محلول مادر تأیید نشده است.")
      : t("پرونده قابل صدور نیست. وضعیت مراحل را بررسی کنید.")}</p>
    {data?.final_solution_l !== undefined && <>
      <p>{t("حجم نهایی")} <bdi>{data.final_solution_l}</bdi> {t("لیتر")} · {t("pH محاسباتی")} <bdi>{data.modeled_final_ph ?? t("نامشخص")}</bdi>
        {" · "}{t("EC تخمینی (dS/m)")} <bdi>{data.estimated_ec_ds_m ?? t("نامشخص")}</bdi></p>
      {data.crop_context && <p>{t("مشخصات کشت: محصول")} <bdi>{t(catalog?.crops[data.crop_context.crop]?.name_fa || data.crop_context.crop)}</bdi> · {t("روش")} <bdi>{t(systems[data.crop_context.system] || data.crop_context.system)}</bdi>
        {" · "}{t("بستر")} <bdi>{t(substrateLabels[data.crop_context.substrate] || data.crop_context.substrate)}</bdi> · {t("مرحله")} <bdi>{t(formulaStageLabels[data.crop_context.growth_stage] || data.crop_context.growth_stage)}</bdi>
        {data.crop_context.production_environment && <> · {t("محیط")} <bdi>{t(data.crop_context.production_environment)}</bdi></>}</p>}
      <p>{t("مرجع اهداف")} <bdi>{data.target_reference}</bdi></p>
      {data.cost_report && <p>{t("هزینه مستند کود و آب:")} <bdi>{data.cost_report.total_batch_cost ?? t("ناقص / نامشخص")} {data.cost_report.currency ?? ""}</bdi></p>}
      {review.target_provenance && <p>{t("وضعیت مرجع")} <bdi>{t(review.target_provenance.origin)}</bdi>{review.target_provenance.profile_id && <> · {t("شناسه فرمول")} <bdi>{review.target_provenance.profile_id}</bdi></>}{review.target_provenance.revision_sha256 && <small> · <bdi>{review.target_provenance.revision_sha256}</bdi></small>}</p>}
      {data.water_input_evidence && <WaterReport evidence={data.water_input_evidence} />}
      {data.water_target_comparison && <details open><summary>{t("سهم آب در مقایسه با اهداف محلول")}</summary>
        <table><thead><tr><th>{t("عنصر")}</th><th>{t("هدف mg/L")}</th><th>{t("سهم گزارش‌شده آب mg/L")}</th><th>{t("حداقل مازاد آب mg/L")}</th></tr></thead><tbody>
          {Object.entries(data.water_target_comparison).map(([element, row]) =>
            <tr key={element}><td><bdi>{element}</bdi></td><td><bdi>{row.target_mg_l}</bdi></td>
              <td><bdi>{row.reported_water_mg_l.toPrecision(5)}</bdi>
                {row.unreported_sources.length > 0 && <small> · {t("اندازه‌گیری ناقص")}</small>}</td>
              <td><bdi>{row.minimum_water_excess_mg_l.toPrecision(5)}</bdi></td></tr>)}
        </tbody></table>
        {(data.water_target_comparison.S?.minimum_water_excess_mg_l ?? 0) > 0 &&
          <p className="notice">{t("گوگرد آب به‌تنهایی از هدف بالاتر است. پیش از افزودن منابع سولفاتی، سهم آب، منبع جایگزین و تأمین سایر عناصر همراه را بررسی کنید.")}</p>}
        {(data.water_target_comparison.B?.minimum_water_excess_mg_l ?? 0) > 0 &&
          <p className="notice">{t("بور آب به‌تنهایی از هدف بالاتر است. حذف کود بور این مازاد را برطرف نمی‌کند. مقدار بور منبع آب جایگزین و شرایط منطقه ریشه را بررسی کنید.")}</p>}
      </details>}
      <h3>{data.stock_plan?.tanks ? t("جمع کود مصرفی") : t("محلول مستقیم: مقدار کود برای حجم نهایی بالا")}</h3>
      <table><thead><tr><th>{t("کود")}</th><th>{t("جرم kg")}</th></tr></thead><tbody>
        {Object.entries(data.fertilizer_masses_kg ?? {}).map(([id, mass]) =>
          <tr key={id}><td><bdi>{id}</bdi></td><td><bdi>{mass}</bdi></td></tr>)}
      </tbody></table>
      {data.stock_plan?.tanks && <>
        <h3>{t("برنامه مخازن مستقل")} {Object.keys(data.stock_plan.tanks).length === 8 ? t("A تا H") : t("محلول مادر")}</h3>
        <p>{t("آب حامل")} <bdi>{data.stock_plan.carrier_water_l}</bdi> {t("لیتر")} · {t("جرم کل کود")} <bdi>{data.stock_plan.total_salt_g}</bdi> {t("گرم")}. {t("موازنهٔ حجم و جرم صرفاً فیزیکی است و تأیید حلالیت مخلوط محسوب نمی‌شود.")}</p>
        <table><thead><tr><th>{t("مخزن")}</th><th>{t("حجم نهایی محلول مادر L")}</th><th>{t("تزریق L/m³")}</th><th>{t("ظرفیت L / دما °C")}</th><th>{t("کل نمک g/L")}</th><th>{t("کود: جرم g و غلظت g/L")}</th></tr></thead>
          <tbody>{Object.entries(data.stock_plan.tanks).map(([id, tank]) =>
            <tr key={id}><td><bdi>{id}</bdi></td><td><bdi>{tank.stock_used_l}</bdi></td><td><bdi>{tank.injection_l_per_m3_final}</bdi></td>
              <td><bdi>{tank.capacity_l} / {tank.temperature_c}</bdi></td>
              <td><bdi>{tank.combined_salt_g_l}</bdi></td>
              <td>{tank.fertilizers.map(salt => <div key={salt.id}>
                <bdi>{salt.id}</bdi>: <bdi>{salt.total_g}</bdi> {t("گرم")} · <bdi>{salt.stock_g_l}</bdi> {t("گرم در لیتر")}
              </div>)}</td></tr>)}</tbody>
        </table>
        {data.native_hydrobuddy_stock_delivery && <p>
          {t("کنترل بومی HydroBuddy:")} <bdi>{t(data.native_hydrobuddy_stock_delivery.status)}</bdi>
          {data.native_hydrobuddy_stock_delivery.binary_sha256 &&
            <> · {t("اثرانگشت فایل اجرایی")} <bdi>{data.native_hydrobuddy_stock_delivery.binary_sha256}</bdi></>}
        </p>}
      </>}
      <table><thead><tr><th>{t("عنصر")}</th><th>{t("غلظت mg/L")}</th><th>{t("انحراف mg/L")}</th></tr></thead><tbody>
        {Object.entries(data.modeled_elements_mg_l ?? {}).map(([id, value]) =>
          <tr key={id}><td><bdi>{id}</bdi></td><td><bdi>{value}</bdi></td>
            <td><bdi>{data.target_deviation_mg_l?.[id] ?? "—"}</bdi></td></tr>)}
      </tbody></table>
    </>}
    <details><summary>{t("گزارش مراحل و هشدارها")}</summary>
      <dl>{Object.entries(stageLabels).map(([name, label]) => stages[name] &&
        <div key={name}><dt>{t(label)}</dt><dd><bdi>{t(stages[name].reason || stages[name].status)}</bdi></dd></div>)}</dl>
      <ul>{data?.warnings?.map(warning => <li key={warning}><bdi>{t(warning)}</bdi></li>)}</ul>
    </details>
    <button type="button" onClick={download}>{t("دریافت پرونده JSON")}</button>
    <button type="button" className="secondary" onClick={() => window.print()}>{t("چاپ / ذخیره PDF")}</button>
    <small>{t("شناسه پیگیری")} <bdi>{review.trace_id}</bdi></small>
  </section>;
}

type ReferenceRecord = {
  formula_id: string; source_id: string; source_title?: string; source_publisher?: string;
  source_page?: number; formula_type: string; stage_en?: string; substrate_en?: string;
  selectable_for_research_draft: boolean; active_profile_id?: string; selection_blocker?: string;
};

type ResearchRecord = {
  profile_id: string; title: string; source: string; source_pdf_page?: number;
  selectable_for_research_draft: boolean; elemental_mg_l?: Record<string, number>;
  reference_elemental_mg_l?: Record<string, number>; systems?: string[]; substrates?: string[];
  stages?: string[]; growth_stage?: string; bank_blocker?: string;
};
type ReferenceBank = {formulas: ReferenceRecord[]; research_profiles: ResearchRecord[]};

function ReferenceBankPanel({crop, options}: {crop: string; options: FormulaOption[]}) {
  const {language, t} = useLanguage();
  const en = language === "en";
  const [opened, setOpened] = useState(false);
  const [bank, setBank] = useState<ReferenceBank>();
  const [failure, setFailure] = useState(false);
  useEffect(() => {
    setBank(undefined); setFailure(false);
    if (!opened) return;
    const controller = new AbortController();
    const query = new URLSearchParams({crop});
    request<ReferenceBank>(`/api/v1/nutrition/reference-bank?${query}`, undefined, controller.signal)
      .then(data => {if (!controller.signal.aborted) setBank(data);})
      .catch(() => {if (!controller.signal.aborted) setFailure(true);});
    return () => controller.abort();
  }, [crop, opened]);
  const blockers: Record<string, string> = {
    "Root-zone target is not a delivered fertigation formula": "هدف ناحیه ریشه، فرمول محلول تحویلی کودآبیاری نیست.",
    "Total nitrogen needs a documented nitrate/ammonium split": "نیتروژن کل به تفکیک مستند نیترات و آمونیوم نیاز دارد.",
    "Crop context or scientific validation not yet complete": "انطباق شرایط کشت یا اعتبارسنجی علمی هنوز کامل نیست."
  };
  const records = bank?.formulas ?? [];
  const linked = new Set(records.map(row => row.active_profile_id).filter(Boolean));
  const research = (bank?.research_profiles ?? []).filter(row => !linked.has(row.profile_id));
  const eligibleIds = new Set(options.map(row => row.id));
  return <section aria-label={en ? "Scientific formula reference bank" : "بانک مرجع علمی فرمول‌ها"}>
    <button type="button" className="secondary" aria-expanded={opened} onClick={() => setOpened(v=>!v)}>
      {en ? "Scientific formula reference bank" : "بانک مرجع علمی فرمول‌ها"}
    </button>
    {opened && <div className="notice">
      <p>{en ? "Published references for the selected crop. This list is read-only; use the context-filtered selector above to load a calculation target." : "مراجع منتشرشده برای محصول انتخابی. این فهرست فقط خواندنی است؛ برای بارگذاری هدف محاسبه از انتخاب‌گر منطبق با شرایط کشت در بالا استفاده کنید."}</p>
      {failure ? <p role="alert">{en ? "Reference bank unavailable. Close and reopen to retry." : "بانک مرجع در دسترس نیست. برای تلاش مجدد فهرست را ببندید و باز کنید."}</p> :
       !bank ? <p role="status">{en ? "Loading references…" : "در حال بارگذاری مراجع…"}</p> :
       <><p>{en ? "Reference records" : "رکوردهای مرجع"}: {records.length}</p>
       <p>{en ? "Additional research profiles" : "پروفایل‌های پژوهشی تکمیلی"}: {research.length}</p>
       {!records.length && !research.length && <p role="status">{en ? "No documented reference in this bank for this crop. Do not substitute another crop’s formula." : "برای این محصول در بانک مرجع مستندی ثبت نشده است. فرمول محصول دیگری را جایگزین نکنید."}</p>}
       {records.map(row => <details key={row.formula_id}>
         <summary><bdi>{row.formula_id}</bdi> — {row.selectable_for_research_draft ? (en ? "Linked research profile" : "دارای پروفایل پژوهشی متصل") : (en ? "Reference only" : "صرفاً مرجع")}</summary>
         <p>{t("منبع علمی:")} <bdi>{row.source_id}</bdi> · {row.source_publisher || row.source_title || ""} {row.source_page != null && <> · {t("صفحه")} {row.source_page}</>}</p>
         {row.active_profile_id && <p>{t("شناسه فرمول")} <bdi>{row.active_profile_id}</bdi></p>}
         {row.selection_blocker && <p>{en ? row.selection_blocker : blockers[row.selection_blocker] || "نیازمند بررسی علمی؛ قابل بارگذاری نیست."}</p>}
       </details>)}
       {research.map(row => <details key={row.profile_id}>
         <summary><bdi>{row.profile_id}</bdi> — {eligibleIds.has(row.profile_id) ? (en ? "Matches selected context" : "منطبق با شرایط انتخابی") : row.selectable_for_research_draft ? (en ? "Different or incomplete context" : "شرایط متفاوت یا ناقص") : (en ? "Reference only" : "صرفاً مرجع")}</summary>
         <p><bdi>{row.title}</bdi></p>
         <p>{t("منبع علمی:")} <bdi>{row.source}</bdi></p>
         <p>{t("روش کشت")}: {(row.systems ?? []).map(id=>t(systems[id] || id)).join(" / ")} · {t("بستر")}: {(row.substrates ?? []).map(id=>t(substrateLabels[id] || id)).join(" / ")}</p>
         <p>{t("مرحله رشد")}: {(row.stages ?? (row.growth_stage ? [row.growth_stage] : [])).map(id=>t(formulaStageLabels[id] || id)).join(" / ") || t("فرمول پایه؛ مرحله اختصاصی تأیید نشده")}</p>
         {Object.keys(row.elemental_mg_l ?? row.reference_elemental_mg_l ?? {}).length > 0 && <dl>
           {Object.entries(row.elemental_mg_l ?? row.reference_elemental_mg_l ?? {}).map(([key,value]) => <div key={key}><dt><bdi>{key}</bdi></dt><dd><bdi>{value} mg/L</bdi></dd></div>)}
         </dl>}
         {!row.selectable_for_research_draft && <p>{en ? "Research record; not available as an engine target." : "رکورد پژوهشی؛ به‌عنوان هدف موتور قابل بارگذاری نیست."}</p>}
       </details>)}</>}
    </div>}
  </section>;
}

function App() {
  const {language, setLanguage, t} = useLanguage();
  const [catalog, setCatalog] = useState<Catalog>();
  const [fertilizers, setFertilizers] = useState<Record<string, {formula: string}>>({});
  const [crop, setCrop] = useState("bell_pepper");
  const [system, setSystem] = useState("soilless_inert");
  const [substrate, setSubstrate] = useState("perlite");
  const [stage, setStage] = useState("");
  const [options, setOptions] = useState<FormulaOption[]>([]);
  const [formula, setFormula] = useState("");
  const [reference, setReference] = useState("");
  const [loadedFormula, setLoadedFormula] = useState<{profile_id: string; revision_sha256?: string}>();
  const [formulaModified, setFormulaModified] = useState(false);
  const [targets, setTargets] = useState<Targets>({});
  const [selected, setSelected] = useState<string[]>([]);
  const [bothWaters, setBothWaters] = useState(false);
  const [singleWater, setSingleWater] = useState("well");
  const [waterPreview, setWaterPreview] = useState<WaterEvidence>();
  const [previewBusy, setPreviewBusy] = useState(false);
  const waterRevision=useRef(0);
  const waterIds = bothWaters ? ["well","RO"] : [singleWater];
  const [stockAssignmentMode, setStockAssignmentMode] = useState("manual");
  const [tankMode, setTankMode] = useState(0);
  const [advancedChannels, setAdvancedChannels] = useState<string[]>(tankNames);
  const tankIds = tankMode === 0 ? [] : tankMode <= 2 ? tankNames.slice(0, tankMode) : tankNames.filter(id => advancedChannels.includes(id));
  const tankCount = tankIds.length;
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);
  const [review, setReview] = useState<Review>();
  const [catalogError, setCatalogError] = useState("");
  const [contextError, setContextError] = useState("");
  const active = useRef<AbortController | null>(null);
  useEffect(() => {
    const controller = new AbortController();
    Promise.all([
      request<Catalog>("/api/v1/crops", undefined, controller.signal),
      request<Record<string, {formula: string}>>("/api/v1/catalog", undefined, controller.signal)
    ]).then(([cropList, salts]) => {setCatalog(cropList); setFertilizers(salts);})
      .catch(error => {if (!controller.signal.aborted) setCatalogError(error.message);});
    return () => controller.abort();
  }, []);
  useEffect(() => {
    setOptions([]);
    if (!catalog || !substrate || !stage) return;
    const controller = new AbortController();
    const query = new URLSearchParams({crop, system, substrate, stage});
    request<{options: FormulaOption[]}>(`/api/v1/nutrition/formula-options?${query}`, undefined, controller.signal)
      .then(result => {if (controller.signal.aborted) return; setOptions(result.options.filter(x => x.selectable_for_research_draft)); setContextError("");})
      .catch(error => {if (!controller.signal.aborted) setContextError(error.message);});
    return () => controller.abort();
  }, [catalog, crop, system, substrate, stage]);

  useEffect(() => () => active.current?.abort(), []);

  function clearCalculation() {
    waterRevision.current++; setReview(undefined); setWaterPreview(undefined);
  }

  function resetFormula() {
    setFormula(""); setReference(""); setTargets({}); setError("");
    setLoadedFormula(undefined); setFormulaModified(false); clearCalculation();
  }

  async function loadFormula() {
    if (!formula) return;
    clearCalculation();
    setBusy(true); setError("");
    try {
      const result = await request<{targets?: Targets; targets_reference?: string; blockers?: string[]; revision_sha256?: string}>(
        "/api/v1/research-profile/draft", {data: {
          profile_id: formula, crop, system, substrate, stage: stage || null,
          user_confirmed_context: true, macro_only: false
        }});
      if (!result.targets || !result.targets_reference || !result.revision_sha256) {
        throw new Error(result.blockers?.join(" • ") || "این مرجع برای این شرایط قابل استفاده نیست.");
      }
      setTargets(result.targets); setReference(result.targets_reference);
      setLoadedFormula({profile_id: formula, revision_sha256: result.revision_sha256});
      setFormulaModified(false);
    } catch (error) {setError((error as Error).message);}
    finally {setBusy(false);}
  }

  function waterPayload(form: HTMLFormElement, data: FormData) {
    const raw = data.get("well-percent");
    const well = bothWaters ? (raw === "" || raw === null ? NaN : Number(raw)/100) : 1;
    if (!Number.isFinite(well) || well < 0 || well > 1) throw new Error("درصد آب چاه باید بین صفر و صد باشد.");
    const sources = waterIds.map(id=>({id, fraction: bothWaters ? (id==="well"?well:1-well) : 1,
      ...(data.get("water-price-"+id) ? {price_per_m3:Number(data.get("water-price-"+id))} : {})}));
    const panels = Object.fromEntries(waterIds.map(id=>[id, readWater(form,data,id)]));
    for (const panel of Object.values(panels)) {
      if (!panel.human_confirmed || !String(panel.lab_reference ?? "").trim() || !String(panel.report_id ?? "").trim())
        throw new Error("مرجع، شناسه گزارش و تأیید آزمایش هر آب الزامی است.");
      if (panel.observations.some(row=>!row.analyte||!Number.isFinite(row.value)))
        throw new Error("گونه، مقدار و واحد همه ردیف‌های آزمایش آب را بررسی کنید.");
    }
    return {water_mix:{mode:"fixed",sources},lab_sources:panels};
  }

  async function previewWater(form: HTMLFormElement) {
    if (busy || previewBusy) return;
    setPreviewBusy(true); setError(""); setWaterPreview(undefined);
    try {
      const data = new FormData(form);
      const revision=waterRevision.current;
      const result=await request<WaterEvidence>("/api/v1/nutrition/water-preview", waterPayload(form,data));
      if (revision===waterRevision.current) setWaterPreview(result);
    } catch (e) {setError((e as Error).message);}
    finally {setPreviewBusy(false);}
  }

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (active.current || previewBusy) return;
    setReview(undefined);  setError("");
    const form = event.currentTarget;
    const data = new FormData(form);
    const ids = waterIds;
    const userTargets = Object.fromEntries(targetNames.flatMap(id => {
      const value = data.get("target-" + id);
      return value === "" || value === null ? [] : [[id, {value_mg_l: Number(value)}]];
    }));
    if (!catalog || !catalog.crops[crop]?.stages.includes(stage) || !catalog.systems[system]?.includes(substrate)) {
      setError("محصول، مرحله رشد، روش و بستر کشت را بررسی کنید."); return;
    }
    if (formula && !loadedFormula) {setError("ابتدا اهداف فرمول انتخاب‌شده را بارگذاری کنید."); return;}
    if (!Object.keys(userTargets).length || !selected.length) {
      setError("حداقل یک هدف غذایی و یک کود انتخاب کنید."); return;
    }
    const tankMap = (field: string, numeric = false) => Object.fromEntries(tankIds.map(id =>
      [id, numeric ? Number(data.get(field + id)) : data.get(field + id)]));
    const controller = new AbortController();
    const timeout = setTimeout(() => controller.abort("timeout"), 240_000);
    active.current = controller;
    setBusy(true);
    try {
      const water = waterPayload(form,data);
      const currency = String(data.get("price-currency") ?? "").trim().toUpperCase();
      const valuation = data.get("price-date");
      const present = (name: string) => data.get(name) !== null && data.get(name) !== "";
      const priced = selected.some(id=>present("price-"+id)) || ids.some(id=>present("water-price-"+id));
      if (priced && (!/^[A-Z]{3}$/.test(currency) || !valuation)) throw new Error("برای قیمت، ارز سه حرفی و تاریخ لازم است.");
      const payload = {
        batch_id: data.get("batch"), zone_id: data.get("zone"),
        formulation: {
          system, crop, substrate, growth_stage: stage, volume_l: Number(data.get("volume")),
          targets_reference: reference, targets: userTargets,
          water_mix: water.water_mix,
          ...(priced ? {price_context:{currency,valuation_date:valuation}} : {}),
          ...(data.get("area-m2") ? {area_m2:Number(data.get("area-m2"))} : {}),
          ...(data.get("production-environment") ? {production_environment:data.get("production-environment")} : {}),
          ...(data.get("cultivar") ? {cultivar:data.get("cultivar")} : {}),
          fertilizers: selected.map(id => ({id,...(present("price-"+id) ? {price_per_kg:Number(data.get("price-"+id))} : {})}))
        },
        lab_sources: water.lab_sources,
        water_input_contract: "farmer_v1",
        accept_missing_water_elements: data.has("accept-water-missing"),
        accept_missing_targets: data.has("accept-target-missing"),
        ...(loadedFormula ? {formula_selection: {...loadedFormula, user_confirmed_context: true,
          ...(formulaModified ? {override_reference: reference} : {})}} : {}),
        ...(tankCount ? {stock: {
          dilution_factor_by_tank: tankMap("factor", true), capacity_l_by_tank: tankMap("capacity", true),
          stock_water_reference: tankMap("stock-water"), temperature_c_by_tank: tankMap("stock-temp", true),
          same_water_basis: data.get("stock-same-water")==="on",
          assignment_mode: stockAssignmentMode,
          assignment: stockAssignmentMode === "optimize" ? {} : Object.fromEntries(selected.map(id => [id, data.get("assignment-" + id)]))
        }} : {})
      };
      const response=await request<Review>("/v1/nutrition/review", payload, controller.signal);
      setReview(response);
    } catch (error) {
      setError(controller.signal.reason === "timeout" ? "مهلت پاسخ سرویس پایان یافت."
        : controller.signal.aborted ? "درخواست لغو شد." : (error as Error).message);
    } finally {clearTimeout(timeout); active.current = null; setBusy(false);}
  }

  return <main>
    <header><div className="language-control">
      <label>{languages[language].selector}<select value={language}
        onChange={event => setLanguage(event.target.value === "en" ? "en" : "fa")}>
        {Object.entries(languages).map(([code, locale]) => <option key={code} value={code} lang={code}>{locale.name}</option>)}
      </select></label></div><span className="brand">AGRINESRO</span><h1>{t("پرونده تغذیه")}</h1></header>
    <nav className="workspace-nav" aria-label={t("بخش‌های AgrinesRO")}><a href="/soil">{t("تفسیر مستقل آزمایش خاک")}</a></nav>
    {catalogError && <p role="alert" className="error">{t(catalogError)}</p>}
    {!catalog ? !catalogError && <p role="status">{t("در حال دریافت فهرست کشت و کود")}</p> : <form onSubmit={submit} onChange={clearCalculation}>
      <nav className="section-nav" aria-label={t("بخش‌های فرم تغذیه")}>
        <a href="#crop-input">{t("کشت و حجم")}</a>
        <a href="#water-input">{t("آزمایش آب")}</a>
        <a href="#formula-input">{t("فرمول و کود")}</a>
        <a href="#cost-input">{t("هزینه")}</a>
        <a href="#delivery-input">{t("روش تحویل")}</a>
      </nav>
      <fieldset id="crop-input" disabled={busy}><legend>{t("کشت و حجم محلول")}</legend>
        <div className="grid">
          <label>{t("شناسه بچ")}<input name="batch" required /></label>
          <label>{t("شناسه زون")}<input name="zone" required /></label>
          <label>{t("حجم نهایی لیتر")}<input name="volume" type="number" min="0.01" step="any" required /></label>
          <label>{t("سطح کشت m²")}<input name="area-m2" type="number" min="0.01" step="any" /></label>
          <label>{t("محیط تولید")}<select name="production-environment" defaultValue=""><option value="">{t("مشخص نشده")}</option><option value="greenhouse">{t("گلخانه")}</option><option value="open_field">{t("فضای باز")}</option><option value="orchard">{t("باغ")}</option></select></label>
          <label>{t("رقم")}<input name="cultivar" /></label>
          <label>{t("محصول")}<select name="crop" value={crop} onChange={e => {setCrop(e.target.value); setStage(""); resetFormula();}}>
            {Object.entries(catalog.crops).map(([id, crop]) => <option value={id} key={id}>{t(crop.name_fa)}</option>)}
          </select></label>
          <label>{t("روش کشت")}<select name="system" value={system} onChange={e => {
            setSystem(e.target.value); setSubstrate(catalog.systems[e.target.value]?.[0] ?? ""); resetFormula();
          }}>{Object.entries(systems).map(([id, label]) => <option value={id} key={id}>{t(label)}</option>)}</select></label>
          <label>{t("بستر")}<select name="substrate" value={substrate} onChange={e => {setSubstrate(e.target.value); resetFormula();}} required>
            {catalog.systems[system]?.map(item => <option key={item} value={item}>{t(substrateLabels[item] || item)}</option>)}</select></label>
          <label>{t("مرحله رشد")}<select name="growth-stage" value={stage} onChange={e => {setStage(e.target.value); resetFormula();}} required>
            <option value="">{t("انتخاب مرحله")}</option>
            {catalog.crops[crop]?.stages.map(item => <option key={item} value={item}>{t(formulaStageLabels[item] || item)}</option>)}
          </select></label>
        </div>
        {system === "soil_fertigation" && <p className="hint">{t("کودآبیاری خاکی با اهداف محلول انتخابی محاسبه می‌شود؛ تفسیر آزمایش خاک در بخش مستقل است.")}</p>}
      </fieldset>
      <fieldset id="water-input" disabled={busy}><legend>{t("آزمایش آب")}</legend>
        <label className="check"><input type="checkbox" checked={bothWaters}
          onChange={e => setBothWaters(e.target.checked)} /> {t("اختلاط آب چاه و RO")}</label>
        {!bothWaters && <label>{t("نوع آب")}<select value={singleWater} onChange={e=>setSingleWater(e.target.value)}><option value="well">{t("چاه / منبع اصلی")}</option><option value="RO">{t("آب RO")}</option></select></label>}
        {bothWaters && <><label>{t("سهم آب چاه درصد")}<input name="well-percent" type="number" min="0" max="100" step="any" required /></label><p className="hint">{t("سهم RO برابر با باقی‌مانده است. بهینه‌سازی خودکار نسبت به موتور متصل نیست.")}</p></>}
        {waterIds.map(id=><WaterFields key={id} id={id} title={id==="RO"?t("آب RO"):t("آب چاه / منبع اصلی")} />)}
        <button type="button" disabled={previewBusy || busy} className="secondary" onClick={e=>{const form=e.currentTarget.form;if(form) void previewWater(form);}}>{t("بررسی و نمایش آب ورودی HydroBuddy")}</button>
        {waterPreview && <WaterReport evidence={waterPreview} />}
        <label className="check"><input type="checkbox" name="accept-water-missing" /> {t("اگر عنصر گزارش نشده باشد، می‌پذیرم فقط برای محاسبه آزمایشی موتور صفر فرض شود؛ این به معنای اندازه‌گیری صفر نیست.")}</label>
      </fieldset>
      <fieldset id="formula-input" disabled={busy}><legend>{t("فرمول و مواد کودی")}</legend>
        <div className="grid">
          <label>{t("فرمول مرجع")}<select name="formula-profile" value={formula} onChange={e => {resetFormula(); setFormula(e.target.value);}}>
            <option value="">{t("ورود دستی هدف یا انتخاب مرجع")}</option>
            {options.map(item => <option key={item.id} value={item.id}>{item.title} — {item.source} — {formulaContext(item, catalog, t)}</option>)}</select></label>
          <button type="button" className="secondary" disabled={!formula || !stage} onClick={loadFormula}>{t("بارگذاری اهداف مرجع")}</button>
        </div>
        {contextError && <p className="error">{t(contextError)}</p>}
        <ReferenceBankPanel crop={crop} options={options} />
        {stage && !contextError && options.length === 0 && <p className="hint">{language === "en" ? "No matching formula is currently available. Verify the crop, system, substrate and stage or enter documented manual targets." : "فرمول منطبق فعلاً موجود نیست. محصول، روش کشت، بستر و مرحله را بررسی کنید یا اهداف دستی مستند وارد کنید."}</p>}
        {options.filter(item=>item.id===formula).map(item => <div key={item.id} className="notice">
          <p><strong>{t("منبع علمی:")}</strong> {item.source}</p>
          <p><strong>{t("کاربرد فرمول:")}</strong> {formulaContext(item, catalog, t)}</p>
          {item.source_record_id && <p>{t("شناسه رکورد مرجع:")} <bdi>{item.source_record_id}</bdi></p>}
          <p>
          {options.find(item => item.id === formula)?.source_pdf_page && <>
            {" · "}{t("صفحه")} <bdi>{options.find(item => item.id === formula)?.source_pdf_page}</bdi></>}
          {options.find(item => item.id === formula)?.applicability && <>
            {" · "}{t("دامنه کاربرد:")} {options.find(item => item.id === formula)?.applicability}</>}
          {" · "}{t("نیازمند تأیید انطباق مرحله رشد، آزمایش آب و بستر")}</p></div>)}
        <label>{formulaModified ? t("مرجع اصلاح کارشناس") : t("منبع اهداف")}<input name="source-reference" value={reference} onChange={e => {setReference(e.target.value); if (loadedFormula) setFormulaModified(true);}} minLength={6} required /></label>
        {loadedFormula && formulaModified && <p className="hint">{t("هدف مرجع تغییر کرده است؛ مرجع اصلاح را جداگانه وارد کنید. نسخه مرجع در پرونده حفظ می‌شود.")}</p>}
        <div className="grid targets">{targetNames.map(id =>
          <label key={id}><bdi>{id} mg/L</bdi><input name={"target-" + id} type="number" min="0" step="any"
            value={targets[id]?.value_mg_l ?? ""} onChange={e => {
              const value = e.target.valueAsNumber;
              if (loadedFormula && !formulaModified) {setFormulaModified(true); setReference("");}
              setTargets(old => {
                const updated = {...old};
                if (Number.isNaN(value)) delete updated[id]; else updated[id] = {value_mg_l: value};
                return updated;
              });
            }} /></label>)}</div>
        <label className="check"><input type="checkbox" name="accept-target-missing" /> {t("می‌پذیرم اهداف خالی در رابط بومی HydroBuddy صفر ارسال شوند؛ نسخه نیازمند بررسی است.")}</label>
        <details open><summary>{t("انتخاب نمک‌های مرجع")}</summary>
          <div className="grid salts">{Object.entries(fertilizers).map(([id, row]) =>
            <label key={id} className="check"><input type="checkbox" name="fertilizer" value={id} checked={selected.includes(id)}
              onChange={e => setSelected(old => e.target.checked ? [...old, id] : old.filter(x => x !== id))} />
              <bdi>{row.formula} · {id}</bdi></label>)}</div>
        </details>
      </fieldset>
      <fieldset id="cost-input" disabled={busy}><legend>{t("هزینه مستند (اختیاری)")}</legend>
        <div className="grid"><label>{t("ارز (کد سه حرفی)")}<input name="price-currency" maxLength={3} /></label>
        <label>{t("تاریخ قیمت")}<input name="price-date" type="date" /></label>
        {waterIds.map(id=><label key={id}>{t("قیمت آب")} {id} / m³<input name={"water-price-"+id} type="number" min="0" step="any" /></label>)}
        {selected.map(id=><label key={id}>{t("قیمت هر kg")} <bdi>{id}</bdi><input name={"price-"+id} type="number" min="0" step="any" /></label>)}</div>
      </fieldset>
      <fieldset id="delivery-input" disabled={busy}><legend>{t("روش تحویل")}</legend>
        <label>{t("مخازن")}<select id="delivery-mode" name="delivery-mode" aria-label={t("مخازن")} value={tankMode} onChange={e => {setTankMode(Number(e.target.value)); setReview(undefined); }}>
          <option value={0}>{t("محلول مستقیم")}</option>
          <option value={1}>{t("یک مخزن مادر A")}</option>
          {[2, 8].map(n => <option key={n} value={n}>{n === 2 ? t("دو مخزن A و B") : t("یک تا هشت مخزن مستقل A تا H")}</option>)}</select></label>
        {tankMode === 8 && <div className="grid">{tankNames.map(id => <label className="check" key={id}><input type="checkbox" checked={advancedChannels.includes(id)} disabled={advancedChannels.length===1 && advancedChannels.includes(id)} onChange={e => {setAdvancedChannels(old => e.target.checked ? [...old,id] : old.filter(t=>t!==id)); setReview(undefined); }}/>{t("مخزن")} {id}</label>)}</div>}
        {tankIds.map(id => <fieldset key={id}><legend>{t("مخزن")} {id}</legend>
          <div className="grid"><label>{t("ضریب رقیق‌سازی")}<input name={"factor" + id} type="number" min="1.01" step="any" required /></label>
            <label>{t("ظرفیت لیتر")}<input name={"capacity" + id} type="number" min="0.01" step="any" required /></label>
            <label>{t("دمای آب مخزن °C (برای ثبت در پرونده)")}<input name={"stock-temp" + id} type="number" min="0" max="60" step="any" required /></label>
            <label>{t("مرجع آب مخزن")}<input name={"stock-water" + id} minLength={8} required /></label></div>
        </fieldset>)}
        {tankCount > 0 && <label>{t("روش تخصیص کود")}<select value={stockAssignmentMode} onChange={e => setStockAssignmentMode(e.target.value)}><option value="manual">{t("دستی")}</option><option value="optimize">{t("خودکار با جداسازی کلسیم از فسفات و سولفات")}</option></select></label>}
        {tankCount > 0 && <label className="check"><input type="checkbox" name="stock-same-water" required/>{t("آب مخازن و آب حامل دارای مبنای آزمایش‌شده یکسان هستند.")}</label>}
        {tankCount > 0 && stockAssignmentMode === "manual" && <div className="grid">{selected.map(id => <label key={id}><bdi>{id}</bdi>
          <select key={tankIds.join("")+id} name={"assignment-" + id} defaultValue="" required><option value="" disabled>{t("انتخاب مخزن")}</option>
            {tankIds.map(tank => <option key={tank}>{tank}</option>)}</select>
        </label>)}</div>}
      </fieldset>
      <div className="actions"><button disabled={busy || previewBusy}>{t("محاسبه نسخه HydroBuddy")}</button>
        {busy && active.current && <button type="button" className="secondary" onClick={() => active.current?.abort()}>{t("لغو")}</button>}
        {busy && <span role="status">{t("در حال دریافت نتیجه")}</span>}</div>
    </form>}
    {error && <p role="alert" className="error">{t(error)}</p>}
    {review && <Result review={review} catalog={catalog} />}
  </main>;
}

createRoot(document.getElementById("root")!).render(<LanguageProvider><App /></LanguageProvider>);
