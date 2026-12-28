// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Persian (`fa`).
class AppLocalizationsFa extends AppLocalizations {
  AppLocalizationsFa([String locale = 'fa']) : super(locale);

  @override
  String get appName => 'StarrIQ';

  @override
  String get onboardingHeadline => 'تحلیل‌گر و مربی هوشمند براول استارز';

  @override
  String get onboardingSubtitle =>
      'تگ اکانت خود را وارد کنید تا آمار زنده، بتل کارت، موتور Rust و مربی Gemini 3.1 Flash-Lite آماده شوند.';

  @override
  String get playerTagLabel => 'تگ بازیکن';

  @override
  String get playerTagPlaceholder => 'مثلاً 2PP8Q9L';

  @override
  String get playerTagInvalid =>
      'تگ معتبر نیست (فقط حروف 0289PYLQGRJCUV مجازند)';

  @override
  String get playerTagHintO => 'حرف O به‌صورت خودکار به عدد 0 تبدیل می‌شود.';

  @override
  String get connectAccount => 'اتصال به اکانت';

  @override
  String get previewDemoMode => 'ورود با اکانت نمایشی (Demo Mode)';

  @override
  String get syncStepProfile => 'دریافت پروفایل';

  @override
  String get syncStepRust => 'تحلیل موتور Rust';

  @override
  String get syncStepAi => 'آماده‌سازی هوش مصنوعی';

  @override
  String get navDashboard => 'داشبورد';

  @override
  String get navBrawlers => 'براولرها';

  @override
  String get navAiCoach => 'مربی AI';

  @override
  String get navSeason => 'سیزن';

  @override
  String get navSettings => 'تنظیمات';

  @override
  String get battleCardTitle => 'بتل کارت';

  @override
  String get battleCardEditHint => 'آپلود اسکرین‌شات برای خواندن با Gemini';

  @override
  String get trophyRoad => 'مسیر کاپ';

  @override
  String get highestTrophies => 'بیشترین کاپ';

  @override
  String trophiesToNextReward(String count) {
    return '$count کاپ تا جایزه بعدی';
  }

  @override
  String trophiesTo100k(String count) {
    return '$count کاپ تا ۱۰۰,۰۰۰';
  }

  @override
  String get rankedTitle => 'رنکد';

  @override
  String get rankedHighest => 'بالاترین';

  @override
  String get prestigeTitle => 'پرستیژ و بردها';

  @override
  String get powerIndexLabel => 'شاخص قدرت';

  @override
  String get wins3v3 => 'برد ۳v۳';

  @override
  String get winsSolo => 'سولو';

  @override
  String get winsDuo => 'دوئو';

  @override
  String get vaultTitle => 'گنجینه منابع';

  @override
  String get gemsLabel => 'جم';

  @override
  String get coinsLabel => 'سکه';

  @override
  String get powerPointsLabel => 'پاور پوینت';

  @override
  String get blingLabel => 'بلینگ';

  @override
  String get syncVault => 'همگام‌سازی';

  @override
  String get syncVaultTitle => 'همگام‌سازی جم و منابع';

  @override
  String get syncVaultDesc =>
      'موجودی را دستی وارد کنید یا اسکرین‌شات لابی را با Gemini 3.1 Flash-Lite اسکن کنید.';

  @override
  String get scanScreenshot => 'اسکن اسکرین‌شات با Gemini';

  @override
  String get saveResources => 'ذخیره موجودی';

  @override
  String get rustAiInsightTitle => 'پیشنهاد موتور Rust + هوش مصنوعی';

  @override
  String get easyPushLabel => 'آسان‌ترین پوش کاپ';

  @override
  String get topUpgradeLabel => 'اولویت بعدی پاور ۱۱';

  @override
  String get openFullAiAnalysis => 'تحلیل کامل با هوش مصنوعی';

  @override
  String get searchBrawlersHint => 'جستجوی براولر (فارسی یا انگلیسی)...';

  @override
  String get filterAll => 'همه';

  @override
  String get filterPower11 => 'پاور ۱۱';

  @override
  String get filterHypercharged => 'هایپرشارژ';

  @override
  String get filterUpgradePriority => 'اولویت ارتقا';

  @override
  String get filterHighestTrophies => 'بیشترین کاپ';

  @override
  String get filterEasyPush => 'پوش آسان';

  @override
  String get starPowersLabel => 'استار پاورها';

  @override
  String get gadgetsLabel => 'گجت‌ها';

  @override
  String get gearsLabel => 'گیرها';

  @override
  String get hyperchargeLabel => 'هایپرشارژ';

  @override
  String get ownedLabel => 'فعال';

  @override
  String get missingLabel => 'قفل';

  @override
  String get rustUpgradeScore => 'امتیاز اولویت ارتقای Rust';

  @override
  String get costToPower11 => 'هزینه تا پاور ۱۱';

  @override
  String get pushPotential => 'پتانسیل پوش کاپ';

  @override
  String get askAiAboutBrawler => 'پرسش از StarrIQ درباره این براولر';

  @override
  String get activeSeasonBadge => 'سیزن فعال';

  @override
  String get seasonEndsIn => 'زمان باقی‌مانده تا پایان سیزن و دریافت خودکار';

  @override
  String get seasonRewardsTitle => 'جوایز کلیدی سیزن';

  @override
  String get newAndUpcomingTitle => 'براولرهای جدید و آینده';

  @override
  String get activeMapsMetaTitle => 'مپ‌های فعال و متای زنده';

  @override
  String get brawlerNewBadge => 'جدید';

  @override
  String get brawlerUpcomingBadge => 'به‌زودی';

  @override
  String get brawlerOwnedP11 => 'آماده در اکانت (پاور ۱۱)';

  @override
  String get aiCoachTitle => 'StarrIQ AI';

  @override
  String aiConnectedStatus(String tag, String trophies, String gems) {
    return 'متصل به $tag • $trophies کاپ • $gems جم';
  }

  @override
  String get aiWelcomeMessage =>
      'سلام! من StarrIQ AI هستم و به تمام آمار زنده اکانتت، تحلیل موتور Rust و وضعیت جم‌ها متصلم. هر سوال استراتژیک داری بپرس یا اسکرین‌شات شاپ/لابی بفرست تا دقیق آنالیزش کنم.';

  @override
  String get aiPromptAudit => 'تحلیل سنگین اکانتم';

  @override
  String get aiPromptGems => 'با جم‌هام چیکار کنم؟';

  @override
  String get aiPromptPower11 => 'کدوم براولر رو لول ۱۱ کنم؟';

  @override
  String get aiPromptSeason => 'بهترین پلن برای سیزن بعد';

  @override
  String get aiInputHint => 'سوال خود را از مربی StarrIQ بپرسید...';

  @override
  String get aiToolExecuting => 'در حال بررسی آمار زنده...';

  @override
  String get aiOfflineNotice =>
      'خطا در اتصال به Worker. آدرس Worker و کلید Gemini را بررسی کنید.';

  @override
  String get settingsTitle => 'تنظیمات و درباره توسعه‌دهنده';

  @override
  String get preferencesGroup => 'تنظیمات اپلیکیشن';

  @override
  String get languageLabel => 'زبان اپلیکیشن';

  @override
  String get persianLabel => 'فارسی (RTL)';

  @override
  String get englishLabel => 'English (LTR)';

  @override
  String get hapticsAndRefreshLabel => 'هپتیک دقیق و قفل ۱۲۰ هرتز';

  @override
  String get hapticsAndRefreshSub =>
      'فعال‌سازی موتور ویبره و حداکثر نرخ نوسازی نمایشگر توسط Kotlin';

  @override
  String get playerTagManagerLabel => 'مدیریت تگ اکانت';

  @override
  String get switchTagAction => 'تغییر تگ';

  @override
  String get clearCacheAction => 'پاک‌سازی کش تصاویر و API';

  @override
  String get cacheClearedToast => 'کش با موفقیت پاک شد.';

  @override
  String get aboutDeveloperTitle => 'توسعه‌دهنده و معمار اصلی';

  @override
  String get developerName => 'حسین حمیدی (Hossein Hamidi)';

  @override
  String get developerRole => 'Lead Developer & Architect';

  @override
  String get developerBio =>
      'توسعه‌دهنده ۱۶ ساله اندروید و علاقه‌مند به هوش مصنوعی از ایران؛ سازنده ابزارها و اپلیکیشن‌های هوشمند نسل جدید.';

  @override
  String get techStackTitle => 'معماری ۴ زبانه StarrIQ';

  @override
  String get viewGithubButton => 'پروفایل GitHub';

  @override
  String get refreshAction => 'به‌روزرسانی';

  @override
  String get closeAction => 'بستن';

  @override
  String get daysShort => 'روز';

  @override
  String get hoursShort => 'ساعت';

  @override
  String get minutesShort => 'دقیقه';

  @override
  String get secondsShort => 'ثانیه';

  @override
  String get demoDataBadge => 'حالت نمایشی';

  @override
  String get liveApiBadge => 'متصل زنده';

  @override
  String get visionAnalyzing =>
      'در حال آنالیز اسکرین‌شات با Gemini 3.1 Flash-Lite...';

  @override
  String get pyIntelTitle => 'هوش تحلیلی عمیق Python';

  @override
  String get pySourceLive => 'Python ML Live';

  @override
  String get pySourceKv => 'Python KV Meta';

  @override
  String get pySourceFallback => 'Edge Fallback';

  @override
  String get pyRecentWr => 'وین‌ریت اخیر';

  @override
  String get pyStreakLabel => 'روند فعلی';

  @override
  String get pyTiltLockedIn => 'LOCKED IN';

  @override
  String get pyTiltStable => 'STABLE';

  @override
  String get pyTiltWarning => 'TILT WARNING';

  @override
  String get pyTiltHigh => 'HIGH TILT';

  @override
  String get pyNemesisAlert => 'دشمن اصلی (Nemesis)';

  @override
  String get pyCounterPick => 'کانتر پیشنهادی P11';

  @override
  String pyPushForecastLabel(String matches, String target, String hours) {
    return 'تقریباً $matches بازی تا $target کاپ (~$hours ساعت)';
  }

  @override
  String get pySheetTitle => 'گزارش هوش عمیق Python ML';

  @override
  String get pyModeMasteryTitle => 'تسلط بر مودها (با بازه اطمینان ویلسون)';

  @override
  String get pyTopNemesisTitle => '۵ براولر مزاحم اصلی (Nemesis)';

  @override
  String get pyHighVelocityTitle =>
      '۶ براولر پرسرعت برای پوش کاپ (Monte Carlo)';

  @override
  String get pyEconomyRoiTitle => 'بهینه‌ساز بازدهی منابع (ROI)';

  @override
  String get aiPromptBattleLog => 'تحلیل بتل‌لاگ و تیلت من';

  @override
  String get aiPromptPushForecast => 'چند دست تا کاپ بعدی؟';

  @override
  String get techStackTitle5 => 'معماری ۵ زبانه StarrIQ';

  @override
  String get pythonStackTitle => 'Python (3.13+)';

  @override
  String get pythonStackDesc =>
      'موتور سنگین ML متا، روانشناسی بتل‌لاگ و شبیه‌ساز Monte Carlo';
}
