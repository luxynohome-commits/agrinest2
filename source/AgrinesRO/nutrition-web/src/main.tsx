import {useEffect, useRef, useState} from "react";
import type {FormEvent} from "react";
import {createRoot} from "react-dom/client";
import {request} from "./api";
import type {Catalog, FormulaOption, Review, Targets} from "./api";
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
function formulaContext(item: FormulaOption, catalog: Catalog): string {
  return [catalog.crops[item.crop]?.name_fa || item.crop,
    item.systems.map(id=>systems[id] || id).join(" / "),
    item.substrates.map(id=>substrateLabels[id] || id).join(" / "),
    item.stage_verified ? item.stages.map(id=>formulaStageLabels[id] || id).join(" / ") :
      "فرمول پایه؛ مرحله اختصاصی تأیید نشده"].join(" · ");
}
const targetNames = ["NO3_N", "NH4_N", "P", "K", "Ca", "Mg", "S", "Na", "Cl",
  "Fe", "Mn", "Zn", "Cu", "B", "Mo"];
const species = ["Ca", "Mg", "Na", "K", "Cl", "HCO3", "CO3", "NO3", "NO3-N",
  "NH4", "NH4-N", "SO4", "SO4-S", "PO4", "PO4-P", "P", "Fe", "Mn", "Zn", "Cu", "B", "Mo"];
const tankNames = ["A", "B", "C", "D", "E", "F", "G", "H"];
const stageLabels: Record<string, string> = {hydrobuddy_reference: "HydroBuddy", nutrition_dossier: "نسخه محاسبه‌شده"};

function WaterFields({id, title}: {id: string; title: string}) {
  const [rows, setRows] = useState([0]);
  const next = useRef(1);
  return <fieldset>
    <legend>{title}</legend>
    <div className="grid">
      <label>مرجع برگه آزمایش<input name={id + "-ref"} required /></label>
      <label>شناسه گزارش<input name={id + "-report"} required /></label>
      <label>pH<input name={id + "-ph"} type="number" min="0.01" max="14" step="any" required /></label>
      <label>دمای آب °C<input name={id + "-temp"} type="number" min="0" max="60" step="any" required /></label>
      <label>EC آب dS/m<input name={id + "-ec"} type="number" min="0" step="any" /></label>
      <label>چگالی آب kg/L (اختیاری)<input name={id + "-density"} type="number" min="0.000001" step="any" />
        <span className="hint">برای ppm بر مبنای mg/kg؛ در صورت خالی بودن، موتور تقریب ۱ kg/L را با هشدار به کار می‌برد.</span>
      </label>
      <label>قلیائیت mg/L بر حسب CaCO₃<input name={id + "-alk"} type="number" min="0" step="any" />
        <span className="hint">اگر HCO₃ یا CO₃ را در جدول وارد می‌کنید، این خانه را خالی بگذارید.</span>
      </label>
    </div>
    {rows.map(row => <div className="reading" key={row} data-reading={id}>
      <label>گونه شیمیایی<select data-species defaultValue="" required>
        <option value="" disabled>انتخاب</option>
        {species.map(s => <option key={s}>{s}</option>)}
      </select></label>
      <label>غلظت<input data-value type="number" min="0" step="any" required /></label>
      <label>واحد<select data-unit><option>mg/L</option><option>ppm</option><option>µmol/L</option><option>mmol/L</option><option>meq/L</option><option>ug/L</option></select></label>
      <label>روش آزمایش (در صورت درج در برگه)<input data-method /></label>
      <button type="button" className="secondary" disabled={rows.length === 1}
        onClick={() => setRows(items => items.filter(i => i !== row))}>حذف</button>
    </div>)}
    <button type="button" className="secondary" disabled={rows.length >= 22}
      onClick={() => { const id = next.current++; setRows(items => [...items, id]); }}>افزودن اندازه‌گیری</button>
    <label className="check"><input type="checkbox" name={id + "-confirmed"} required /> اعداد را با برگه آزمایش تطبیق دادم</label>
  </fieldset>;
}

function readWater(form: HTMLFormElement, data: FormData, id: string) {
  const observations = Array.from(form.querySelectorAll<HTMLElement>(`[data-reading="${id}"]`),
    row => ({
      analyte: row.querySelector<HTMLSelectElement>("[data-species]")!.value,
      value: row.querySelector<HTMLInputElement>("[data-value]")!.valueAsNumber,
      unit: row.querySelector<HTMLSelectElement>("[data-unit]")!.value,
      ...(row.querySelector<HTMLInputElement>("[data-method]")?.value.trim() ? {method: row.querySelector<HTMLInputElement>("[data-method]")!.value.trim()} : {})
    }));
  observations.push({analyte: "pH", value: Number(data.get(id + "-ph")), unit: "unitless"});
  const ec = data.get(id + "-ec");
  if (ec) observations.push({analyte: "EC", value: Number(ec), unit: "dS/m"});
  const alk = data.get(id + "-alk");
  const density = data.get(id + "-density");
  return {
    sample_type: "water", human_confirmed: data.has(id + "-confirmed"), observations,
    lab_reference: data.get(id + "-ref"), report_id: data.get(id + "-report"),
    temperature_c: Number(data.get(id + "-temp")),
    ...(alk ? {alkalinity_mg_l_as_caco3: Number(alk)} : {}),
    ...(density ? {density_kg_l: Number(density)} : {})
  };
}

function Result({review}: {review: Review}) {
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
    <h2>دستور کودی HydroBuddy</h2>
    <p className="notice">{["engineering_dossier_requires_review","native_result_requires_review"].includes(data?.status)
      ? "مقادیر زیر مستقیماً از HydroBuddy آمده‌اند؛ اعتبارسنجی میدانی و سازگاری محلول مادر تأیید نشده است."
      : "پرونده قابل صدور نیست. وضعیت مراحل را بررسی کنید."}</p>
    {data?.final_solution_l !== undefined && <>
      <p>حجم نهایی <bdi>{data.final_solution_l}</bdi> لیتر · pH محاسباتی <bdi>{data.modeled_final_ph ?? "نامشخص"}</bdi>
        {" · "}EC تخمینی (dS/m) <bdi>{data.estimated_ec_ds_m ?? "نامشخص"}</bdi></p>
      {data.crop_context && <p>مشخصات کشت: محصول <bdi>{data.crop_context.crop}</bdi> · روش <bdi>{data.crop_context.system}</bdi>
        {" · "}بستر <bdi>{data.crop_context.substrate}</bdi> · مرحله <bdi>{data.crop_context.growth_stage}</bdi>
        {data.crop_context.production_environment && <> · محیط <bdi>{data.crop_context.production_environment}</bdi></>}</p>}
      <p>مرجع اهداف <bdi>{data.target_reference}</bdi></p>
      {data.cost_report && <p>هزینه مستند کود و آب: <bdi>{data.cost_report.total_batch_cost ?? "ناقص / نامشخص"} {data.cost_report.currency ?? ""}</bdi></p>}
      {review.target_provenance && <p>وضعیت مرجع <bdi>{review.target_provenance.origin}</bdi>{review.target_provenance.profile_id && <> · شناسه فرمول <bdi>{review.target_provenance.profile_id}</bdi></>}{review.target_provenance.revision_sha256 && <small> · <bdi>{review.target_provenance.revision_sha256}</bdi></small>}</p>}
      <h3>{data.stock_plan?.tanks ? "جمع کود مصرفی" : "محلول مستقیم: مقدار کود برای حجم نهایی بالا"}</h3>
      <table><thead><tr><th>کود</th><th>جرم kg</th></tr></thead><tbody>
        {Object.entries(data.fertilizer_masses_kg ?? {}).map(([id, mass]) =>
          <tr key={id}><td><bdi>{id}</bdi></td><td><bdi>{mass}</bdi></td></tr>)}
      </tbody></table>
      {data.stock_plan?.tanks && <>
        <h3>برنامه مخازن مستقل {Object.keys(data.stock_plan.tanks).length === 8 ? "A تا H" : "محلول مادر"}</h3>
        <p>آب حامل <bdi>{data.stock_plan.carrier_water_l}</bdi> لیتر · جرم کل کود <bdi>{data.stock_plan.total_salt_g}</bdi> گرم.
          موازنهٔ حجم و جرم صرفاً فیزیکی است و تأیید حلالیت مخلوط محسوب نمی‌شود.</p>
        <table><thead><tr><th>مخزن</th><th>حجم نهایی محلول مادر L</th><th>تزریق L/m³</th><th>ظرفیت L / دما °C</th><th>کل نمک g/L</th><th>کود: جرم g و غلظت g/L</th></tr></thead>
          <tbody>{Object.entries(data.stock_plan.tanks).map(([id, tank]) =>
            <tr key={id}><td><bdi>{id}</bdi></td><td><bdi>{tank.stock_used_l}</bdi></td><td><bdi>{tank.injection_l_per_m3_final}</bdi></td>
              <td><bdi>{tank.capacity_l} / {tank.temperature_c}</bdi></td>
              <td><bdi>{tank.combined_salt_g_l}</bdi></td>
              <td>{tank.fertilizers.map(salt => <div key={salt.id}>
                <bdi>{salt.id}</bdi>: <bdi>{salt.total_g}</bdi> گرم · <bdi>{salt.stock_g_l}</bdi> گرم در لیتر
              </div>)}</td></tr>)}</tbody>
        </table>
        {data.native_hydrobuddy_stock_delivery && <p>
          کنترل بومی HydroBuddy: <bdi>{data.native_hydrobuddy_stock_delivery.status}</bdi>
          {data.native_hydrobuddy_stock_delivery.binary_sha256 &&
            <> · اثرانگشت فایل اجرایی <bdi>{data.native_hydrobuddy_stock_delivery.binary_sha256}</bdi></>}
        </p>}
      </>}
      <table><thead><tr><th>عنصر</th><th>غلظت mg/L</th><th>انحراف mg/L</th></tr></thead><tbody>
        {Object.entries(data.modeled_elements_mg_l ?? {}).map(([id, value]) =>
          <tr key={id}><td><bdi>{id}</bdi></td><td><bdi>{value}</bdi></td>
            <td><bdi>{data.target_deviation_mg_l?.[id] ?? "—"}</bdi></td></tr>)}
      </tbody></table>
    </>}
    <details><summary>گزارش مراحل و هشدارها</summary>
      <dl>{Object.entries(stageLabels).map(([name, label]) => stages[name] &&
        <div key={name}><dt>{label}</dt><dd><bdi>{stages[name].reason || stages[name].status}</bdi></dd></div>)}</dl>
      <ul>{data?.warnings?.map(warning => <li key={warning}><bdi>{warning}</bdi></li>)}</ul>
    </details>
    <button type="button" onClick={download}>دریافت پرونده JSON</button>
    <button type="button" className="secondary" onClick={() => window.print()}>چاپ / ذخیره PDF</button>
    <small>شناسه پیگیری <bdi>{review.trace_id}</bdi></small>
  </section>;
}

function App() {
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
  const [waterMode, setWaterMode] = useState("fixed");
  const [stockAssignmentMode, setStockAssignmentMode] = useState("manual");
  const [tankMode, setTankMode] = useState(0);
  const [advancedChannels, setAdvancedChannels] = useState<string[]>(tankNames);
  const tankIds = tankMode === 0 ? [] : tankMode === 2 ? tankNames.slice(0, 2) : tankNames.filter(id => advancedChannels.includes(id));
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
    setReview(undefined);  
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

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (active.current) return;
    setReview(undefined);  setError("");
    const form = event.currentTarget;
    const data = new FormData(form);
    const ids = bothWaters ? ["well", "RO"] : ["well"];
    const userTargets = Object.fromEntries(targetNames.flatMap(id => {
      const value = data.get("target-" + id);
      return value === "" || value === null ? [] : [[id, {value_mg_l: Number(value)}]];
    }));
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
      const optimized = bothWaters && waterMode === "optimize";
      const well = bothWaters ? Number(data.get("well-percent")) / 100 : 1;
      const lower = Number(data.get("well-min")) / 100;
      const upper = Number(data.get("well-max")) / 100;
      if (optimized && (lower < 0 || upper > 1 || lower > upper)) throw new Error("محدوده سهم آب چاه نامعتبر است.");
      const sources = optimized ? [{id:"well", min_fraction:lower, max_fraction:upper},
        {id:"RO", min_fraction:1-upper, max_fraction:1-lower}] : ids.map(id => ({id, fraction: id === "well" ? well : 1 - well}));
      const currency = String(data.get("price-currency") ?? "").trim().toUpperCase();
      const valuation = data.get("price-date");
      const present = (name: string) => data.get(name) !== null && data.get(name) !== "";
      const priced = selected.some(id=>present("price-"+id)) || ids.some(id=>present("water-price-"+id));
      if (priced && (!/^[A-Z]{3}$/.test(currency) || !valuation)) throw new Error("برای قیمت، ارز سه حرفی و تاریخ لازم است.");
      const withWaterPrices = sources.map(source => ({...source,
        ...(present("water-price-"+source.id) ? {price_per_m3:Number(data.get("water-price-"+source.id))} : {})}));
      const payload = {
        batch_id: data.get("batch"), zone_id: data.get("zone"),
        formulation: {
          system, crop, substrate, growth_stage: stage, volume_l: Number(data.get("volume")),
          targets_reference: reference, targets: userTargets,
          water_mix: {mode: optimized ? "optimize" : "fixed", sources:withWaterPrices},
          ...(priced ? {price_context:{currency,valuation_date:valuation}} : {}),
          ...(data.get("area-m2") ? {area_m2:Number(data.get("area-m2"))} : {}),
          ...(data.get("production-environment") ? {production_environment:data.get("production-environment")} : {}),
          ...(data.get("cultivar") ? {cultivar:data.get("cultivar")} : {}),
          fertilizers: selected.map(id => ({id,...(present("price-"+id) ? {price_per_kg:Number(data.get("price-"+id))} : {})}))
        },
        lab_sources: Object.fromEntries(ids.map(id => [id, readWater(form, data, id)])),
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
    <header><span className="brand">AGRINESRO</span><h1>پرونده تغذیه</h1></header>
    <nav aria-label="بخش‌های AgrinesRO"><a href="/climate">اقلیم هوشمند گلخانه</a> <a href="/soil">تفسیر مستقل آزمایش خاک</a></nav>
    {catalogError && <p role="alert" className="error">{catalogError}</p>}
    {!catalog ? !catalogError && <p role="status">در حال دریافت فهرست کشت و کود</p> : <form onSubmit={submit} onChange={clearCalculation}>
      <fieldset disabled={busy}><legend>کشت و حجم محلول</legend>
        <div className="grid">
          <label>شناسه بچ<input name="batch" required /></label>
          <label>شناسه زون<input name="zone" required /></label>
          <label>حجم نهایی لیتر<input name="volume" type="number" min="0.01" step="any" required /></label>
          <label>سطح کشت m²<input name="area-m2" type="number" min="0.01" step="any" /></label>
          <label>محیط تولید<select name="production-environment" defaultValue=""><option value="">مشخص نشده</option><option value="greenhouse">گلخانه</option><option value="open_field">فضای باز</option><option value="orchard">باغ</option></select></label>
          <label>رقم<input name="cultivar" /></label>
          <label>محصول<select name="crop" value={crop} onChange={e => {setCrop(e.target.value); setStage(""); resetFormula();}}>
            {Object.entries(catalog.crops).map(([id, crop]) => <option value={id} key={id}>{crop.name_fa}</option>)}
          </select></label>
          <label>روش کشت<select name="system" value={system} onChange={e => {
            setSystem(e.target.value); setSubstrate(catalog.systems[e.target.value]?.[0] ?? ""); resetFormula();
          }}>{Object.entries(systems).map(([id, label]) => <option value={id} key={id}>{label}</option>)}</select></label>
          <label>بستر<select name="substrate" value={substrate} onChange={e => {setSubstrate(e.target.value); resetFormula();}} required>
            {catalog.systems[system]?.map(item => <option key={item}>{item}</option>)}</select></label>
          <label>مرحله رشد<select name="growth-stage" value={stage} onChange={e => {setStage(e.target.value); resetFormula();}} required>
            <option value="">انتخاب مرحله</option>
            {catalog.crops[crop]?.stages.map(item => <option key={item}>{item}</option>)}
          </select></label>
        </div>
        {system === "soil_fertigation" && <p className="hint">کودآبیاری خاکی با اهداف محلول انتخابی محاسبه می‌شود؛ تفسیر آزمایش خاک در بخش مستقل است.</p>}
      </fieldset>
      <fieldset disabled={busy}><legend>آزمایش آب</legend>
        <label className="check"><input type="checkbox" checked={bothWaters}
          onChange={e => setBothWaters(e.target.checked)} /> اختلاط آب چاه و RO</label>
        {bothWaters && <label>روش تعیین نسبت<select value={waterMode} onChange={e => setWaterMode(e.target.value)}>
          <option value="fixed">نسبت ثابت</option><option value="optimize">بهینه‌سازی در محدوده مجاز</option></select></label>}
        {bothWaters && waterMode === "fixed" && <label>سهم آب چاه درصد<input name="well-percent" type="number" min="0" max="100" step="any" required /></label>}
        {bothWaters && waterMode === "optimize" && <div className="grid">
          <label>حداقل سهم چاه درصد<input name="well-min" type="number" min="0" max="100" step="any" required /></label>
          <label>حداکثر سهم چاه درصد<input name="well-max" type="number" min="0" max="100" step="any" required /></label>
        </div>}
        <WaterFields id="well" title={bothWaters ? "آب چاه" : "منبع آب"} />
        {bothWaters && <WaterFields id="RO" title="آب RO" />}
      </fieldset>
      <fieldset disabled={busy}><legend>فرمول و مواد کودی</legend>
        <div className="grid">
          <label>فرمول مرجع<select name="formula-profile" value={formula} onChange={e => {resetFormula(); setFormula(e.target.value);}}>
            <option value="">ورود دستی هدف یا انتخاب مرجع</option>
            {options.map(item => <option key={item.id} value={item.id}>{item.title} — {item.source} — {formulaContext(item, catalog)}</option>)}</select></label>
          <button type="button" className="secondary" disabled={!formula || !stage} onClick={loadFormula}>بارگذاری اهداف مرجع</button>
        </div>
        {contextError && <p className="error">{contextError}</p>}
        {options.filter(item=>item.id===formula).map(item => <div key={item.id} className="notice">
          <p><strong>منبع علمی:</strong> {item.source}</p>
          <p><strong>کاربرد فرمول:</strong> {formulaContext(item, catalog)}</p>
          {item.source_record_id && <p>شناسه رکورد مرجع: <bdi>{item.source_record_id}</bdi></p>}
          <p>
          {options.find(item => item.id === formula)?.source_pdf_page && <>
            {" · "}صفحه <bdi>{options.find(item => item.id === formula)?.source_pdf_page}</bdi></>}
          {options.find(item => item.id === formula)?.applicability && <>
            {" · "}دامنه کاربرد: {options.find(item => item.id === formula)?.applicability}</>}
          {" · "}نیازمند تأیید انطباق مرحله رشد، آزمایش آب و بستر</p></div>)}
        <label>{formulaModified ? "مرجع اصلاح کارشناس" : "منبع اهداف"}<input name="source-reference" value={reference} onChange={e => {setReference(e.target.value); if (loadedFormula) setFormulaModified(true);}} minLength={6} required /></label>
        {loadedFormula && formulaModified && <p className="hint">هدف مرجع تغییر کرده است؛ مرجع اصلاح را جداگانه وارد کنید. نسخه مرجع در پرونده حفظ می‌شود.</p>}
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
        <details open><summary>انتخاب نمک‌های مرجع</summary>
          <div className="grid salts">{Object.entries(fertilizers).map(([id, row]) =>
            <label key={id} className="check"><input type="checkbox" name="fertilizer" value={id} checked={selected.includes(id)}
              onChange={e => setSelected(old => e.target.checked ? [...old, id] : old.filter(x => x !== id))} />
              <bdi>{row.formula} · {id}</bdi></label>)}</div>
        </details>
      </fieldset>
      <fieldset disabled={busy}><legend>هزینه مستند (اختیاری)</legend>
        <div className="grid"><label>ارز (کد سه حرفی)<input name="price-currency" maxLength={3} /></label>
        <label>تاریخ قیمت<input name="price-date" type="date" /></label>
        {(bothWaters ? ["well","RO"] : ["well"]).map(id=><label key={id}>قیمت آب {id} / m³<input name={"water-price-"+id} type="number" min="0" step="any" /></label>)}
        {selected.map(id=><label key={id}>قیمت هر kg <bdi>{id}</bdi><input name={"price-"+id} type="number" min="0" step="any" /></label>)}</div>
      </fieldset>
      <fieldset disabled={busy}><legend>روش تحویل</legend>
        <label>مخازن<select id="delivery-mode" name="delivery-mode" aria-label="مخازن" value={tankMode} onChange={e => {setTankMode(Number(e.target.value)); setReview(undefined); }}>
          <option value={0}>محلول مستقیم</option>
          {[2, 8].map(n => <option key={n} value={n}>{n === 2 ? "دو مخزن A و B" : "یک تا هشت مخزن مستقل A تا H"}</option>)}</select></label>
        {tankMode === 8 && <div className="grid">{tankNames.map(id => <label className="check" key={id}><input type="checkbox" checked={advancedChannels.includes(id)} disabled={advancedChannels.length===1 && advancedChannels.includes(id)} onChange={e => {setAdvancedChannels(old => e.target.checked ? [...old,id] : old.filter(t=>t!==id)); setReview(undefined); }}/>مخزن {id}</label>)}</div>}
        {tankIds.map(id => <fieldset key={id}><legend>مخزن {id}</legend>
          <div className="grid"><label>ضریب رقیق‌سازی<input name={"factor" + id} type="number" min="1.01" step="any" required /></label>
            <label>ظرفیت لیتر<input name={"capacity" + id} type="number" min="0.01" step="any" required /></label>
            <label>دمای آب °C<input name={"stock-temp" + id} type="number" min="0" max="60" step="any" required /></label>
            <label>مرجع آب مخزن<input name={"stock-water" + id} minLength={8} required /></label></div>
        </fieldset>)}
        {tankCount > 0 && <label>روش تخصیص کود<select value={stockAssignmentMode} onChange={e => setStockAssignmentMode(e.target.value)}><option value="manual">دستی</option><option value="optimize" disabled>تخصیص خودکار — هنوز متصل نیست</option></select></label>}
        {tankCount > 0 && <label className="check"><input type="checkbox" name="stock-same-water" required/>آب مخازن و آب حامل دارای مبنای آزمایش‌شده یکسان هستند.</label>}
        {tankCount > 0 && stockAssignmentMode === "manual" && <div className="grid">{selected.map(id => <label key={id}><bdi>{id}</bdi>
          <select key={tankIds.join("")+id} name={"assignment-" + id} defaultValue="" required><option value="" disabled>انتخاب مخزن</option>
            {tankIds.map(tank => <option key={tank}>{tank}</option>)}</select>
        </label>)}</div>}
      </fieldset>
      <div className="actions"><button disabled={busy}>محاسبه نسخه HydroBuddy</button>
        {busy && active.current && <button type="button" className="secondary" onClick={() => active.current?.abort()}>لغو</button>}
        {busy && <span role="status">در حال دریافت نتیجه</span>}</div>
    </form>}
    {error && <p role="alert" className="error">{error}</p>}
    {review && <Result review={review} />}
  </main>;
}

createRoot(document.getElementById("root")!).render(<App />);
