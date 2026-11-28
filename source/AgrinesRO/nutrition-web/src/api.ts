export type Catalog = {
  crops: Record<string, {name_fa: string; stages: string[]}>;
  systems: Record<string, string[]>;
};
export type FormulaOption = {
  id: string;
  title: string;
  source: string;
  selectable_for_research_draft: boolean;
  source_pdf_page?: number | null;
  applicability?: string;
  source_record_id?: string;
  crop: string;
  systems: string[];
  substrates: string[];
  stages: string[];
  stage_verified: boolean;
};
export type Targets = Record<string, {value_mg_l: number}>;
export type WaterEvidence = {
  sources: {id:string; fraction:number; measured_elements_mg_l:Record<string,number>; unreported_elements:string[]; ignored_for_native:string[]; laboratory_panel:unknown;
    conductivity?: {reported_ds_m:number; measurement_temperature_c:number|null;
      ec_25c_ds_m:number|null; status:string} | null}[];
  native_water_input_mg_l:Record<string,number>;
  requires_missing_confirmation:boolean;
  warnings:string[];
};
export type Dossier = {
  water_input_evidence?: WaterEvidence;
  water_target_comparison?: Record<string, {target_mg_l: number; reported_water_mg_l: number;
    minimum_water_excess_mg_l: number; unreported_sources: string[]}>;
  native_target_input_mg_l?: Record<string,number>;
  unspecified_targets?: string[];
  status: string;
  final_solution_l?: number;
  delivery?: string;
  fertilizer_masses_kg?: Record<string, number>;
  modeled_elements_mg_l?: Record<string, number>;
  target_deviation_mg_l?: Record<string, number>;
  modeled_final_ph?: number | null;
  target_reference?: string;
  crop_context?: {crop: string; system: string; substrate: string; growth_stage: string; production_environment?: string | null};
  cost_report?: {total_batch_cost?: number | null; currency?: string | null};
  estimated_ec_ds_m?: number | null;
  warnings?: string[];
  stock_plan?: {carrier_water_l?: number; total_salt_g?: number; tanks?: Record<string, {
    stock_used_l: number; injection_l_per_m3_final: number; capacity_l: number; temperature_c: number; combined_salt_g_l: number;
    fertilizers: {id: string; total_g: number; stock_g_l: number}[]
  }>};
  native_hydrobuddy_stock_delivery?: {status: string; binary_sha256?: string; field_use_approved: false};
};
export type Review = {
  trace_id: string;
  target_provenance?: {origin: string; reference_verified: boolean; profile_id?: string; revision_sha256?: string | null};
  result: {
    stages: Record<string, {status: string; reason?: string}> & {
      nutrition_dossier: Dossier;
    };
  };
};

export async function request<T>(path: string, body?: object, signal?: AbortSignal,
  timeoutMs = path === "/v1/nutrition/review" ? 240_000 : 20_000): Promise<T> {
  // The shared Web/Windows/Mobile form must not wait indefinitely for a catalog.
  const controller = new AbortController();
  const relay = () => controller.abort(signal?.reason);
  if (signal?.aborted) relay();
  else signal?.addEventListener("abort", relay, {once: true});
  let timedOut = false;
  const timer = setTimeout(() => {
    timedOut = true;
    controller.abort();
  }, timeoutMs);
  try {
    const response = await fetch(path, {
      signal: controller.signal,
      ...(body ? {
        method: "POST",
        headers: {"Content-Type": "application/json"},
        body: JSON.stringify(body)
      } : {})
    });
    if (!response.headers.get("content-type")?.includes("application/json")) {
      throw new Error("پاسخ سرویس محاسبات خواندنی نیست.");
    }
    const payload = await response.json();
    if (!response.ok) {
      const detail = payload.detail;
      const message = Array.isArray(detail)
        ? detail.map(x => `${x.loc?.join(" / ")} — ${x.msg}`).join("\n")
        : typeof detail === "string" ? detail : "";
      throw new Error(message || `خطای سرویس ${response.status}`);
    }
    return payload as T;
  } catch (error) {
    if (timedOut) throw new Error("مهلت پاسخ سرویس پایان یافت.");
    if (signal?.aborted) throw new Error("درخواست لغو شد.");
    if (error instanceof TypeError) throw new Error("ارتباط با سرویس محاسبات برقرار نشد.");
    throw error;
  } finally {
    clearTimeout(timer);
    signal?.removeEventListener("abort", relay);
  }
}
