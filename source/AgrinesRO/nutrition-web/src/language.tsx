import {createContext, useContext, useEffect, useState} from "react";
import type {ReactNode} from "react";

export const languages = {
  fa: {name: "فارسی", direction: "rtl", title: "تغذیه | AgrinesRO", selector: "زبان"},
  en: {name: "English", direction: "ltr", title: "Nutrition | AgrinesRO", selector: "Language"},
} as const;
type Language = keyof typeof languages;

function supported(value: string | null): Language | undefined {
  return value === "fa" || value === "en" ? value : undefined;
}

function initialLanguage(): Language {
  const params = new URLSearchParams(window.location.search);
  const host = supported(params.get("ui_lang"));
  const hint = supported(params.get("lang"));
  try { return host ?? supported(localStorage.getItem(storageKey)) ?? hint ?? "fa"; }
  catch { return host ?? hint ?? "fa"; }
}
const storageKey = "agrinesro.language";
const english: Record<string, string> = {
  "حجم نهایی": "Final volume",
  "لیتر": "L",
  "pH محاسباتی": "Modeled pH",
  "EC تخمینی (dS/m)": "Estimated EC (dS/m)",
  "مشخصات کشت: محصول": "Crop context: crop",
  "روش": "System",
  "مرحله": "Stage",
  "محیط": "Environment",
  "مرجع اهداف": "Target reference",
  "هزینه مستند کود و آب:": "Documented fertilizer and water cost:",
  "ناقص / نامشخص": "Incomplete / unknown",
  "وضعیت مرجع": "Reference status",
  "شناسه فرمول": "Formula ID",
  "اندازه‌گیری ناقص": "Incomplete measurement",
  "برنامه مخازن مستقل": "Independent stock tank plan",
  "A تا H": "A–H",
  "محلول مادر": "Stock solution",
  "آب حامل": "Carrier water",
  "جرم کل کود": "Total fertilizer mass",
  "گرم": "g",
  "گرم در لیتر": "g/L",
  "موازنهٔ حجم و جرم صرفاً فیزیکی است و تأیید حلالیت مخلوط محسوب نمی‌شود.": "The volume and mass balance is physical only; it does not establish mixture solubility.",
  "کنترل بومی HydroBuddy:": "Native HydroBuddy check:",
  "اثرانگشت فایل اجرایی": "Executable hash",
  "پاسخ سرویس محاسبات خواندنی نیست.": "The calculation service response is unreadable.",
  "ارتباط با سرویس محاسبات برقرار نشد.": "Unable to reach the calculation service.",
  "هیدروپونیک باز": "Open hydroponic system",
  "هیدروپونیک بسته": "Closed hydroponic system",
  "بستر خنثی": "Inert soilless substrate",
  "بستر آلی": "Organic soilless substrate",
  "کودآبیاری خاکی": "Soil fertigation",
  "خاک": "Soil",
  "کوکوپیت": "Coco coir",
  "پیت": "Peat",
  "پرلیت": "Perlite",
  "پشم سنگ": "Rockwool",
  "کشت در آب عمیق (DWC)": "Deep water culture (DWC)",
  "لایه نازک محلول (NFT)": "Nutrient film technique (NFT)",
  "پوکه": "Pumice",
  "شن": "Gravel",
  "پوست درخت": "Bark",
  "هواکشت": "Aeroponics",
  "نشاکاری": "Transplanting",
  "رشد رویشی": "Vegetative growth",
  "گل‌دهی": "Flowering",
  "تشکیل میوه": "Fruit set",
  "پر شدن میوه": "Fruit filling",
  "برداشت": "Harvest",
  "تشکیل سر": "Head formation",
  "فرمول پایه؛ مرحله اختصاصی تأیید نشده": "Base formula; stage-specific applicability not verified",
  "SO₄ — سولفات، بر مبنای جرم یون": "SO₄ — sulfate, on an ion-mass basis",
  "SO₄-S — گوگرد سولفاتی، بر مبنای جرم S": "SO₄-S — sulfate sulfur, on an elemental S mass basis",
  "S — گوگرد، بر مبنای جرم S": "S — sulfur, on an elemental S mass basis",
  "نسخه محاسبه‌شده": "Calculated prescription",
  "pH (اگر گزارش شده)": "pH (if reported)",
  "دمای آب °C (اگر گزارش شده)": "Water temperature (°C, if reported)",
  "واحد EC": "EC unit",
  "ضریب خطی جبران دستگاه (%/°C)": "Instrument linear compensation coefficient (%/°C)",
  "مرجع ضریب و دامنهٔ معتبر آن": "Coefficient reference and valid range",
  "چگالی آب kg/L (اختیاری)": "Water density (kg/L, optional)",
  "برای ppm بر مبنای mg/kg؛ در صورت خالی بودن، موتور تقریب ۱ kg/L را با هشدار به کار می‌برد.": "For ppm on an mg/kg basis; if blank, the engine uses an approximation of 1 kg/L with a warning.",
  "قلیائیت mg/L بر حسب CaCO₃": "Alkalinity (mg/L as CaCO₃)",
  "اگر HCO₃ یا CO₃ را در جدول وارد می‌کنید، این خانه را خالی بگذارید.": "Leave this field blank if HCO₃ or CO₃ is entered in the table.",
  "برای گوگرد، شکل نوشته‌شده روی برگه را انتخاب کنید. مقدار SO₄ به S تبدیل می‌شود. مقدار جرمی SO₄-S یا S مستقیماً بر مبنای S خوانده می‌شود. برای یک نمونه فقط یکی را وارد کنید.": "For sulfur, select the reporting basis on the laboratory report. SO₄ is converted to S. SO₄-S or S mass values are read directly as elemental S. Enter only one for each sample.",
  "روش آزمایش (در صورت درج در برگه)": "Analytical method (if reported)",
  "افزودن اندازه‌گیری": "Add measurement",
  "اعداد را با برگه آزمایش تطبیق دادم": "I verified the values against the laboratory report",
  "گزارش ورودی آب به موتور": "Engine water-input report",
  "EC گزارش‌شده": "Reported EC",
  "دمای اندازه‌گیری": "Measurement temperature",
  "EC در ۲۵ °C": "EC at 25 °C",
  "نامشخص": "Unknown",
  "نامعین": "Undetermined",
  " · برآورد با ضریب خطی مستند": " · Estimated using a documented linear coefficient",
  " · جبران‌شده در گزارش": " · Temperature-compensated in the report",
  " · دما یا ضریب مستند لازم است": " · Temperature or documented coefficient is required",
  " · مبنای دمایی گزارش نامشخص است": " · Report temperature basis is unknown",
  "عناصر گزارش‌نشده:": "Unreported elements:",
  "عنصر": "Element",
  "ورودی مخلوط mg/L": "Blended input (mg/L)",
  "صفرهای مربوط به مقادیر گزارش‌نشده فرض محاسباتی‌اند، نه نتیجه آزمایش.": "Zeros for unreported values are computational assumptions, not analytical results.",
  "pH، EC و قلیائیت به عنوان مستند ورودی نگه داشته می‌شوند؛ از این گزارش pH نهایی یا مقدار اسید استنباط نشود.": "pH, EC and alkalinity are retained as input evidence; do not infer final pH or acid dosage from this report.",
  "مقادیر زیر مستقیماً از HydroBuddy آمده‌اند؛ اعتبارسنجی میدانی و سازگاری محلول مادر تأیید نشده است.": "The values below come directly from HydroBuddy; field validation and stock-solution compatibility have not been verified.",
  "پرونده قابل صدور نیست. وضعیت مراحل را بررسی کنید.": "The dossier cannot be issued. Review the stage statuses.",
  "سهم آب در مقایسه با اهداف محلول": "Water contribution versus nutrient solution targets",
  "هدف mg/L": "Target (mg/L)",
  "سهم گزارش‌شده آب mg/L": "Reported water contribution (mg/L)",
  "حداقل مازاد آب mg/L": "Minimum excess from water (mg/L)",
  "گوگرد آب به‌تنهایی از هدف بالاتر است. پیش از افزودن منابع سولفاتی، سهم آب، منبع جایگزین و تأمین سایر عناصر همراه را بررسی کنید.": "Sulfur from water alone exceeds the target. Before adding sulfate sources, review water contribution, alternative sources and associated nutrient supply.",
  "بور آب به‌تنهایی از هدف بالاتر است. حذف کود بور این مازاد را برطرف نمی‌کند. مقدار بور منبع آب جایگزین و شرایط منطقه ریشه را بررسی کنید.": "Boron from water alone exceeds the target. Omitting boron fertilizer will not remove this excess. Review boron in alternative water sources and root-zone conditions.",
  "جمع کود مصرفی": "Total fertilizer requirement",
  "محلول مستقیم: مقدار کود برای حجم نهایی بالا": "Direct solution: fertilizer quantity for the final volume shown above",
  "کود": "Fertilizer",
  "جرم kg": "Mass (kg)",
  "حجم نهایی محلول مادر L": "Final stock solution volume (L)",
  "تزریق L/m³": "Injection rate (L/m³)",
  "ظرفیت L / دما °C": "Capacity (L) / temperature (°C)",
  "کل نمک g/L": "Total salts (g/L)",
  "کود: جرم g و غلظت g/L": "Fertilizer: mass (g) and concentration (g/L)",
  "غلظت mg/L": "Concentration (mg/L)",
  "انحراف mg/L": "Deviation (mg/L)",
  "گزارش مراحل و هشدارها": "Stage report and warnings",
  "شناسه پیگیری": "Trace ID",
  "کودآبیاری خاکی با اهداف محلول انتخابی محاسبه می‌شود؛ تفسیر آزمایش خاک در بخش مستقل است.": "Soil fertigation is calculated using the selected nutrient solution targets; soil analysis is interpreted in the separate module.",
  "سهم RO برابر با باقی‌مانده است. بهینه‌سازی خودکار نسبت به موتور متصل نیست.": "The RO fraction is the remainder. Automatic blend-ratio optimization is not connected to the engine.",
  "شناسه رکورد مرجع:": "Reference record ID:",
  "صفحه": "Page",
  "دامنه کاربرد:": "Scope of applicability:",
  "نیازمند تأیید انطباق مرحله رشد، آزمایش آب و بستر": "Requires verification against growth stage, water analysis and substrate",
  "هدف مرجع تغییر کرده است؛ مرجع اصلاح را جداگانه وارد کنید. نسخه مرجع در پرونده حفظ می‌شود.": "The reference target was modified; enter the adjustment reference separately. The original reference is retained in the dossier.",
  "قیمت آب": "Water price",
  "قیمت هر kg": "Price per kg",
  "pH و دمای آب را در محدوده مجاز وارد کنید.": "Enter pH and water temperature within their valid ranges.",
  "ضریب جبران EC و مرجع آن را با هم وارد کنید.": "Enter the EC compensation coefficient and its reference together.",
  "این مرجع برای این شرایط قابل استفاده نیست.": "This reference is not applicable to these conditions.",
  "درصد آب چاه باید بین صفر و صد باشد.": "Well-water percentage must be between 0 and 100.",
  "مرجع، شناسه گزارش و تأیید آزمایش هر آب الزامی است.": "Reference, report ID and verification are required for each water sample.",
  "گونه، مقدار و واحد همه ردیف‌های آزمایش آب را بررسی کنید.": "Check the species, value and unit for every water analysis row.",
  "محصول، مرحله رشد، روش و بستر کشت را بررسی کنید.": "Check the crop, growth stage, growing system and substrate.",
  "ابتدا اهداف فرمول انتخاب‌شده را بارگذاری کنید.": "Load the selected reference formula targets first.",
  "حداقل یک هدف غذایی و یک کود انتخاب کنید.": "Select at least one nutrient target and one fertilizer.",
  "برای قیمت، ارز سه حرفی و تاریخ لازم است.": "Pricing requires a three-letter currency code and valuation date.",
  "مهلت پاسخ سرویس پایان یافت.": "The service request timed out.",
  "درخواست لغو شد.": "The request was cancelled.",
  "پرونده تغذیه": "Nutrition workspace",
  "تفسیر مستقل آزمایش خاک": "Soil report interpretation",
  "بخش‌های AgrinesRO": "AgrinesRO services",
  "بخش‌های فرم تغذیه": "Nutrition form sections",
  "کشت و حجم": "Crop and volume",
  "کشت و حجم محلول": "Crop and solution volume",
  "آزمایش آب": "Water analysis",
  "فرمول و کود": "Formula and fertilizers",
  "فرمول و مواد کودی": "Formula and fertilizer materials",
  "هزینه": "Costs",
  "هزینه مستند (اختیاری)": "Documented costs (optional)",
  "روش تحویل": "Delivery method",
  "شناسه بچ": "Batch ID",
  "شناسه زون": "Zone ID",
  "حجم نهایی لیتر": "Final volume (L)",
  "سطح کشت m²": "Growing area (m²)",
  "محیط تولید": "Growing environment",
  "مشخص نشده": "Unspecified",
  "گلخانه": "Greenhouse",
  "فضای باز": "Open field",
  "باغ": "Orchard",
  "رقم": "Cultivar",
  "محصول": "Crop",
  "روش کشت": "Growing system",
  "بستر": "Substrate",
  "مرحله رشد": "Growth stage",
  "انتخاب مرحله": "Select a stage",
  "نوع آب": "Water source",
  "چاه / منبع اصلی": "Well / primary source",
  "آب چاه / منبع اصلی": "Well water / primary source",
  "آب RO": "RO water",
  "اختلاط آب چاه و RO": "Blend well and RO water",
  "سهم آب چاه درصد": "Well-water share (%)",
  "بررسی و نمایش آب ورودی HydroBuddy": "Review HydroBuddy water input",
  "مرجع برگه آزمایش": "Lab report reference",
  "شناسه گزارش": "Report ID",
  "گونه شیمیایی": "Chemical species",
  "غلظت": "Concentration",
  "واحد": "Unit",
  "انتخاب": "Select",
  "حذف": "Remove",
  "مبنای دمایی EC": "EC temperature basis",
  "EC آب": "Water EC",
  "خام در دمای اندازه‌گیری": "Raw at measured temperature",
  "در برگه مشخص نشده": "Unspecified in report",
  "گزارش‌شده در ۲۵ °C": "Reported at 25 °C",
  "فرمول مرجع": "Reference formula",
  "ورود دستی هدف یا انتخاب مرجع": "Enter targets manually or choose a reference",
  "بارگذاری اهداف مرجع": "Load reference targets",
  "منبع علمی:": "Scientific source:",
  "کاربرد فرمول:": "Formula applicability:",
  "مرجع اصلاح کارشناس": "Expert adjustment reference",
  "منبع اهداف": "Target source",
  "انتخاب نمک‌های مرجع": "Select fertilizer salts",
  "ارز (کد سه حرفی)": "Currency (three-letter code)",
  "تاریخ قیمت": "Price date",
  "مخازن": "Tanks",
  "مخزن": "Tank",
  "محلول مستقیم": "Direct solution",
  "یک مخزن مادر A": "Single stock tank A",
  "دو مخزن A و B": "Two tanks A and B",
  "یک تا هشت مخزن مستقل A تا H": "One to eight independent tanks A–H",
  "ضریب رقیق‌سازی": "Dilution factor",
  "ظرفیت لیتر": "Capacity (L)",
  "دمای آب مخزن °C (برای ثبت در پرونده)": "Stock water temperature (°C, for records)",
  "مرجع آب مخزن": "Stock water reference",
  "روش تخصیص کود": "Fertilizer assignment",
  "دستی": "Manual",
  "خودکار با جداسازی کلسیم از فسفات و سولفات": "Automatic with calcium separated from phosphate and sulfate",
  "انتخاب مخزن": "Select a tank",
  "محاسبه نسخه HydroBuddy": "Calculate with HydroBuddy",
  "لغو": "Cancel",
  "در حال دریافت نتیجه": "Calculating",
  "در حال دریافت فهرست کشت و کود": "Loading crops and fertilizers",
  "دریافت پرونده JSON": "Download JSON dossier",
  "چاپ / ذخیره PDF": "Print / save PDF",
  "دستور کودی HydroBuddy": "HydroBuddy fertilizer plan",
  "اگر عنصر گزارش نشده باشد، می‌پذیرم فقط برای محاسبه آزمایشی موتور صفر فرض شود؛ این به معنای اندازه‌گیری صفر نیست.": "For this trial calculation only, allow unreported elements to be treated as zero by the engine; this does not mean that zero was measured.",
  "می‌پذیرم اهداف خالی در رابط بومی HydroBuddy صفر ارسال شوند؛ نسخه نیازمند بررسی است.": "Allow blank targets to be sent as zero. Review the result before use.",
  "آب مخازن و آب حامل دارای مبنای آزمایش‌شده یکسان هستند.": "Stock and carrier water share the same tested basis."
};

const LanguageContext = createContext({
  language: "fa" as Language,
  setLanguage: (_language: Language) => {},
  t: (label: string) => label,
});

export function LanguageProvider({children}: {children: ReactNode}) {
  const [language, setLanguage] = useState<Language>(initialLanguage);

  useEffect(() => {
    const locale = languages[language];
    document.documentElement.lang = language;
    document.documentElement.dir = locale.direction;
    document.title = locale.title;
    try { localStorage.setItem(storageKey, language); } catch { /* Storage may be disabled. */ }
  }, [language]);

  useEffect(() => {
    const change = (event: Event) => {
      const next = (event as CustomEvent<unknown>).detail;
      if (next === "fa" || next === "en") setLanguage(next);
    };
    window.addEventListener("agrinesro:language", change);
    return () => window.removeEventListener("agrinesro:language", change);
  }, []);

  const t = (label: string) => language === "en" ? english[label] ?? label : label;
  return <LanguageContext.Provider value={{language, setLanguage, t}}>{children}</LanguageContext.Provider>;
}

export const useLanguage = () => useContext(LanguageContext);
