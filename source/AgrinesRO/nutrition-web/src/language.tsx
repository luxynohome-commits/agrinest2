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
  const hint = supported(new URLSearchParams(window.location.search).get("lang"));
  try { return supported(localStorage.getItem(storageKey)) ?? hint ?? "fa"; }
  catch { return hint ?? "fa"; }
}
const storageKey = "agrinesro.language";
const english: Record<string, string> = {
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
  "اگر عنصر گزارش نشده باشد، می‌پذیرم فقط برای محاسبه آزمایشی موتور صفر فرض شود؛ این به معنای اندازه‌گیری صفر نیست.": "For this trial calculation, allow missing water elements to be treated as zero.",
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

  const t = (label: string) => language === "en" ? english[label] ?? label : label;
  return <LanguageContext.Provider value={{language, setLanguage, t}}>{children}</LanguageContext.Provider>;
}

export const useLanguage = () => useContext(LanguageContext);
