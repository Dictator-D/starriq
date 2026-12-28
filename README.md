<div align="center">

  <img src="docs/images/logo.png" alt="StarrIQ Logo" width="128" height="128" style="border-radius:28px;" />

  # StarrIQ

  **سوپراپلیکیشن دوزبانه (فارسی RTL + انگلیسی LTR) و اکوسیستم هوش مصنوعی ۵ زبانه برای Brawl Stars**

  *Flagship Bilingual Android Companion & 5-Language AI Analytics Ecosystem for Brawl Stars*

  <p>
    <a href="https://github.com/Dictator-D/starriq/releases/latest">
      <img src="https://img.shields.io/badge/Download-Android%20APK-00E5FF?style=for-the-badge&logo=android&logoColor=06080F" alt="Download APK" />
    </a>
    <img src="https://img.shields.io/badge/Flutter-3.50-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter" />
    <img src="https://img.shields.io/badge/Kotlin-Native%20120Hz-7F52FF?style=for-the-badge&logo=kotlin&logoColor=white" alt="Kotlin" />
    <img src="https://img.shields.io/badge/Rust-starriq__core-FFB800?style=for-the-badge&logo=rust&logoColor=06080F" alt="Rust" />
    <img src="https://img.shields.io/badge/TypeScript-Cloudflare%20Workers-F38020?style=for-the-badge&logo=cloudflare&logoColor=white" alt="Cloudflare Workers" />
    <img src="https://img.shields.io/badge/Python-3.13%2B%20ML-3776AB?style=for-the-badge&logo=python&logoColor=FFD43B" alt="Python 3.13" />
  </p>

  <img src="docs/images/banner.jpg" alt="StarrIQ Hero Banner" width="100%" />

</div>

---

## معرفی پروژه | Overview

<div dir="rtl">

**StarrIQ** یک اپلیکیشن هوشمند، فوق‌العاده سریع و دوزبانه (پیش‌فرض **فارسی راست‌به‌چپ** همراه با سوییچ آنی به **انگلیسی**) برای بازیکنان حرفه‌ای **Brawl Stars** است که با دیزاین سیستم اختصاصی **Obsidian Solar** طراحی شده است.

تمامی محاسبات سنگین، تحلیل‌های آماری بتل‌لاگ، بهینه‌سازی ارتقا به پاور ۱۱، شبیه‌سازی مونت‌کارلو برای پوش کاپ و مربیگری هوش مصنوعی (**Gemini 3.1 Flash-Lite**) در یک معماری واقعی **۵ زبانه** هماهنگ شده‌اند.

> 📥 برای دانلود مستقیم آخرین فایل نصب اندروید (**APK**) به بخش **[Releases](https://github.com/Dictator-D/starriq/releases/latest)** مراجعه کنید و فایل **`app-arm64-v8a-release.apk`** (یا نسخه Universal `app-release.apk`) را دانلود کنید.

</div>

---

## تصاویر و پیش‌نمایش اپلیکیشن | UI Showcase

<div align="center">
  <img src="docs/images/app_showcase.png" alt="StarrIQ Obsidian Solar UI Showcase" width="100%" />
  <br />
  <sub>
    پیش‌نمایش طراحی سیستم <b>Obsidian Solar</b> (داشبورد و بتل کارت، گرید ۳ ستونه براولرها، مربی هوش مصنوعی Gemini 3.1 Flash-Lite و هاب سیزن ۵۷) — رندرشده با فونت واقعی <code>Vazirmatn</code> و دارایی‌های واقعی <code>cdn.brawlify.com</code>.
  </sub>
</div>

---

## معماری ۵ زبانه | 5-Language Polyglot Architecture

| لایه | زبان / فناوری | مسئولیت |
| :--- | :--- | :--- |
| **`/app`** | **Flutter / Dart** | رابط کاربری **Obsidian Solar**، انیمیشن‌های فنری `StarrPressable`، بومی‌سازی RTL/LTR، ۶ صفحه کامل و کش هوشمند تصاویر |
| **`/app/android/.../StarrNativePlugin.kt`** | **Kotlin** | هپتیک دقیق (`VibrationEffect`)، قفل نرخ نوسازی بالا (90Hz/120Hz)، بهینه‌ساز و فشرده‌ساز اسکرین‌شات (`max 1280px`) برای Vision |
| **`/engine`** | **Rust (`starriq_core`)** | موتور تحلیلی فوق‌سریع و بدون پنیک: شاخص قدرت اکانت (`0-100`)، بهینه‌ساز اولویت پاور ۱۱ و محاسبه‌گر Easy Push / ۱۰۰,۰۰۰ کاپ |
| **`/worker`** | **TypeScript (Cloudflare Workers)** | گیت‌وی لبه با Hono، پروکسی رسمی Supercell و `api.brawlapi.com/v1`، کش KV و ارکستراتور **Gemini 3.1 Flash-Lite** با Tool Calling و Vision |
| **`/ai_engine`** | **Python 3.13+ (FastAPI + NumPy/SciPy/scikit-learn)** | صاف‌سازی بیزی متا (Beta-Binomial)، ماتریس سینرژی و کانترپیک پاور ۱۱، روانشناسی بتل‌لاگ و تشخیص Tilt، شبیه‌ساز **Monte Carlo** و بهینه‌ساز ROI |

```text
Flutter UI (Dart)
  ├── Local Haptics / 120Hz / Image Compression ──> Kotlin Native Module (MethodChannel)
  ├── Instant Offline Power Index & Upgrade Math ─> Rust Analytics Engine (dart:ffi / WASM)
  └── Live Stats, Real CDN Art & AI Coach ────────> Cloudflare Worker (TypeScript)
                                                      ├── Official Brawl Stars API / Static-IP Proxy
                                                      ├── BrawlAPI & cdn.brawlify.com
                                                      ├── Gemini 3.1 Flash-Lite (Text + Vision + Tools)
                                                      └── Python 3.13+ ML Engine (FastAPI + 12h KV Cron)
```

---

## قابلیت‌های کلیدی | Key Features

<div dir="rtl">

- **آینه بتل کارت و پروفایل درون‌بازی:** نمایش براولر محبوب، اسلات آیکون‌ها و پین، فیم، پرستیژ، رنکد و نوار پیشرفت مسیر کاپ تا ۱۰۰,۰۰۰.
- **گنجینه منابع و اسکن هوشمند (Gemini Vision):** ثبت دستی یا اسکن مستقیم اسکرین‌شات لابی/شاپ برای خواندن جم، سکه، پاور پوینت و بلینگ.
- **گرید ۳ ستونه براولرها و بازرس عمیق:** جستجوی دوزبانه (فارسی و انگلیسی)، فیلترهای هوشمند Rust و نمایش تجهیزات واقعی (استار پاور، گجت، گیر و هایپرشارژ).
- **هاب سیزن ۵۷ (برالیدیز ۲۰۲۶):** شمارش معکوس زنده ثانیه‌به‌ثانیه، معرفی براولرهای جدید و آینده (`Vince`، `Cosmo`، `Wendy`، `Nori`، `Sirius`، `Bolt`) و مپ‌های فعال با حاشیه سبز برای براولرهای مکس‌شده شما.
- **هوش تحلیلی عمیق Python:** تحلیل وین‌ریت ۲۵ بازی اخیر، استریک، نمره ریسک تیلت (`LOCKED IN` تا `HIGH TILT`)، تسلط مودها با بازه اطمینان ویلسون ۹۵٪، ۵ دشمن اصلی (Nemesis) با پیشنهاد کانترپیک از پاور ۱۱های خودتان و پیش‌بینی تعداد بازی تا هدف با **Monte Carlo**.
- **مربی هوش مصنوعی هیبریدی (`Gemini 3.1 Flash-Lite`):** پاسخ‌دهی عمیق تحلیلی بدون اجرای اضافه ابزار، به‌همراه ۷ ابزار کنترل‌شده (`fetch_live_player_profile`، `get_live_map_meta`، `sync_tracked_resources`، `open_app_section`، `run_upgrade_simulation`، `run_python_deep_audit`، `simulate_trophy_push`).
- **امنیت و حریم خصوصی:** صفر فایل PHP، صفر مجوز Floating Overlay / `SYSTEM_ALERT_WINDOW` و صفر کلید API درون سورس Flutter یا APK.

</div>

---

## راه‌اندازی و دیپلوی | Setup & Deployment

### ۱. بک‌اند Cloudflare Worker (`/worker`)
```bash
cd worker
npm install
npx wrangler kv namespace create STARRIQ_KV
# Replace placeholder `id` and `preview_id` in worker/wrangler.toml
npx wrangler secret put GEMINI_API_KEY
npx wrangler secret put BRAWL_STARS_API_TOKEN
# Optional when hosting `/ai_engine`:
npx wrangler secret put PYTHON_ENGINE_SECRET
npx wrangler deploy
```

> برای تغییر مدل Gemini کافی است مقدار `GEMINI_MODEL` را در `worker/wrangler.toml` ویرایش و دوباره `wrangler deploy` بزنید (بدون نیاز به بیلد مجدد APK).

### ۲. موتور ML پایتون و پایپ‌لاین رایگان ۱۲ ساعته (`/ai_engine`)
```bash
cd ai_engine
uv venv --python 3.13
uv pip install -e ".[dev]"
uv run ruff check --ignore E501 src tests
uv run pytest -v
uv run python -m starriq_py.pipeline.meta_sync --dry-run
uv run uvicorn starriq_py.main:app --host 0.0.0.0 --port 8080
```

با افزودن سکرت‌های `CF_ACCOUNT_ID`، `CF_KV_NAMESPACE_ID` و `CF_API_TOKEN` در GitHub Secrets، ورک‌فلوی `.github/workflows/python-engine.yml` هر ۱۲ ساعت به‌صورت رایگان متای بیزی و ماتریس سینرژی را در `STARRIQ_KV` به‌روزرسانی می‌کند.

### ۳. بیلد خودکار APK با GitHub Actions
ورک‌فلوی `.github/workflows/android-apk.yml` به‌صورت خودکار تست‌های Rust، تایپ‌چک TypeScript، تحلیل و تست‌های Flutter و بیلد release را اجرا کرده و فایل‌های `app-arm64-v8a-release.apk`، `app-armeabi-v7a-release.apk`، `app-x86_64-release.apk` و `app-release.apk` را هم در بخش **Artifacts** و هم در **Releases** منتشر می‌کند.

*(اختیاری)* اگر سکرت `STARRIQ_WORKER_URL` را در تنظیمات مخزن قرار دهید، اپلیکیشن مستقیم به Worker زنده شما متصل می‌شود؛ در غیر این صورت به‌صورت پیش‌فرض روی Demo Mode کامل بالا می‌آید.

---

## توسعه‌دهنده | Developer

<div align="center">

  **حسین حمیدی (Hossein Hamidi)**
  <br />
  *Lead Developer & Architect*
  <br />
  توسعه‌دهنده ۱۶ ساله اندروید و علاقه‌مند به هوش مصنوعی از ایران؛ سازنده ابزارها و اپلیکیشن‌های هوشمند نسل جدید.
  <br /><br />
  <a href="https://github.com/Dictator-D">
    <img src="https://img.shields.io/badge/GitHub-Dictator--D-181717?style=for-the-badge&logo=github" alt="GitHub" />
  </a>

  <br /><br />
  <sub>
    This content is not affiliated with, endorsed, sponsored, or specifically approved by Supercell and Supercell is not responsible for it.
    Assets powered by <code>cdn.brawlify.com</code> & <code>api.brawlapi.com</code>.
  </sub>

</div>
