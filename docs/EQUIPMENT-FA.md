# تجهیزات ساخت — فهرست مرجع
وضعیت: وجود نام فایل در کتابخانه به معنی نصب و سازگاری نیست. ابتدا از آرشیو استفاده کنید. فایل‌های باینری هنوز به مخزن منتقل نشده‌اند مگر با ثبت شاهد.
## فایل‌های اصلی مالک
| فایل دقیق | وظیفه | وضعیت |
|---|---|---|
| AGRINESRO-EQUIPMENT.zip (442854113 bytes) | Windows x64 CPython 3.11 wheels, core/climate | کتابخانه؛ CRC/SHA256 و نصب باقی |
| Chronos-2-Official-Weights.zip | وزن رسمی پیش‌بینی | کتابخانه؛ هش و inference باقی |
| chronos-forecasting.zip | سورس مدل | کتابخانه |
| GreenLight-Gym2.zip | شبیه‌سازی فیزیکی | کتابخانه |
| GreenLightPlus.zip | شبیه‌سازی تکمیلی | کتابخانه؛ wheel 2.5 و EPW بررسی شود |
| HydroBuddy-1.100-Full-Source.zip | مرجع Free Pascal | کتابخانه |
| HydroBuddy-1.100-Windows.exe | نصاب مرجع | کتابخانه |
| HiGHS-1.16.0.zip | حلگر | کتابخانه؛ SciPy در مسیر اصلی |
| Motor-3-0.3.24-FULL-SOURCE.zip | Science | کتابخانه و کد موجود |
| agrinest_science_engine-0.3.24-py3-none-any.whl | بسته Science | کتابخانه |
| Motor-1-0.8.7.dev0-FULL-SOURCE.zip | ANEU مقایسه | کتابخانه |
| Motor-2-1.0.19-FULL-SOURCE.zip | Ultra مقایسه | کتابخانه |
| AgrinesRO-All-Scientific-Resources.zip | آرشیو جامع | کتابخانه |
| 00-نقشه راه Agrines RO.zip | نقشه‌ها، پرامپت، متن بازیابی‌شده گفتگو | کتابخانه |
| 00-AGRINESRO-MASTER-PROMPT-AND-MAPS-v1.0.zip | اصل نقشه‌ها | کتابخانه |
## وابستگی‌ها
Python 3.11 x64؛ FastAPI Uvicorn Pydantic NumPy SciPy pandas SQLAlchemy Alembic Psycopg JSONSchema pytest HTTPX؛ torch CPU, transformers, accelerate, safetensors, huggingface-hub, CasADi, gymnasium. Free Pascal/Lazarus/ALGLIB، C++/CMake برای ساخت native در صورت نیاز؛ Flutter/Dart، Android SDK/JDK، Xcode برای iOS، Node.js/React/TS برای وب. نسخه ها بعد از آزمون قفل شوند. GreenLightPlus اختیاری: Python 3.10، wheel رسمی GreenLightPlus-2.5-py3-none-any.whl، EPW و وابستگی‌های OpenStudio طبق اسکریپت واقعی.
## نصب و آزمون
از source/AgrinesRO روی Windows x64:
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Setup-Scientific-API.ps1 -EquipmentZip "C:\path\AGRINESRO-EQUIPMENT.zip"
```
verify_equipment.py بررسی آرشیو؛ Setup-Science.ps1؛ Setup-Climate-Engines.ps1 و Prepare-Chronos-Wheelhouse.ps1 برای مدل‌های اقلیم. pip check، import، آزمون واقعی و گزارش نسخه/هش لازم است. دستورهای دانلود Termux در بسته نقشه مادر موجود است؛ بسته موجود دوباره دانلود نشود مگر کمبود مشخص.
## انتقال به GitHub
فایل‌های نقشه کوچک: [بارگذاری مستقیم در docs/archives](https://github.com/alidarbandi99/Agrinestro/upload/main/docs/archives) با نام اصلی. فایل‌های بزرگ: [صفحه Releases](https://github.com/alidarbandi99/Agrinestro/releases/new) به عنوان asset یک prerelease خصوصی با نام equipment-v1.0، بدون ادعای انتشار محصول. قبل از بارگذاری مجوز و نبود اطلاعات خصوصی بررسی شود. فایل تجهیزات 443 MB، وزن 478 MB را در Git معمولی نگذارید. نسخه‌های رسمی و SHA256 را ثبت کنید. هیچ کلید یا رمز وارد Git نکنید.
## انتقال منابع علمی پس از بررسی
اسکریپت‌های موجود reference-assets/import_support.py و reference-assets/import_scientific_resources.py حفظ شده‌اند. قبل از اجرا --help و سورس آن‌ها را بررسی کنید؛ برای آرشیو جامع از --vendor --check-only استفاده کنید؛ allowlist فعلی فقط GreenLight-Gym2 و chronos-forecasting را در سورس فعال می‌پذیرد. تنها بعد از بررسی طرح استخراج، مجوزها و عدم بازنویسی سورس، انتقال واقعی را انجام دهید. داده خصوصی و فایل اضافی را وارد Git نکنید.
## موارد حل نشده
عدم دسترسی فعلی به محیط اجرای فایل (ClientError)؛ آزمون ZIP و وابستگی‌ها اجرا نشده، مدل‌ها نصب/تأیید نشده‌اند؛ ابزار فعلی GitHub امکان ارسال مستقیم بایت فایل کتابخانه و مدیریت Release را ندارد. مالک می‌تواند فایل‌های نام‌برده را دستی بارگذاری کند؛ سپس لینک و هش را ثبت کنید.

## اولویت انتقال دستی پس از خانه‌تکانی
چهار فایل ضروری برای شروع نصب و آزمون: AGRINESRO-EQUIPMENT.zip، Chronos-2-Official-Weights.zip، chronos-forecasting.zip، GreenLight-Gym2.zip. هر چهار در کتابخانه شناسایی شده‌اند؛ بارگذاری دستی در [Release خصوصی](https://github.com/alidarbandi99/Agrinestro/releases/new)؛ بسته‌های کوچک نقشه در [docs/archives](https://github.com/alidarbandi99/Agrinestro/upload/main/docs/archives). اگر فایل موجود نیست ابتدا با نام دقیق در کتابخانه جستجو شود. برای API/هسته نیاز فوری به GreenLightPlus، OCR، BoTorch، pyEQL، Reaktoro یا WaterTAP نیست. HiGHS از SciPy تامین می‌شود؛ سورس خام فقط مرجع آرشیوی. HydroBuddy و Science در سورس موجودند؛ ZIP اصلی آن‌ها برای مقایسه لازم است نه نصب مجدد.
هش‌های مورد انتظار از کد موجود (نه محاسبه مجدد بسته مالک): GreenLight-Gym2 ZIP = 48dce82c113b72756eaaeb750d7ea53f30ea2e261de48c8f53ca2a0bed45a96a؛ Chronos source ZIP = 4805e2a1509fb9239ac0965a585448fbdd1c7e52a184eecacfde417dbd153502؛ فایل وزن داخلی Chronos-2 (نه ZIP) = ddcda3c7508bf2528087723e98a20707cc04b7f370ae275a9fd88078ddba4f42. فایل دریافتی حتما با معیار کد بررسی شود.
