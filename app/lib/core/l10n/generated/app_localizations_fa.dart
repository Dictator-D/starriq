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
      'تگ اکانت خود را وارد کنید تا آمار زنده، تاریخچه واقعی مسابقات، اولویت ارتقا و مربی هوشمند آماده شوند.';

  @override
  String get playerTagLabel => 'تگ بازیکن';

  @override
  String get playerTagPlaceholder => 'مثلاً QVCY99CCJ';

  @override
  String get playerTagInvalid =>
      'تگ معتبر نیست (فقط کاراکترهای 0289PYLQGRJCUV مجازند)';

  @override
  String get playerTagHintO => 'حرف O به‌صورت خودکار به عدد 0 تبدیل می‌شود.';

  @override
  String get connectAccount => 'اتصال زنده به اکانت';

  @override
  String get previewDemoMode => 'مشاهده نسخه پیش‌نمایش';

  @override
  String get syncStepProfile => 'دریافت آمار زنده پروفایل';

  @override
  String get syncStepRust => 'بررسی تاریخچه مسابقات و براولرها';

  @override
  String get syncStepAi => 'آماده‌سازی مربی هوشمند';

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
  String get battleCardTitle => 'پروفایل بازیکن';

  @override
  String get battleCardEditHint => 'آمار زنده از سرور رسمی بازی';

  @override
  String get trophyRoad => 'مسیر کاپ';

  @override
  String get highestTrophies => 'بیشترین کاپ';

  @override
  String trophiesToNextReward(String count) {
    return '$count کاپ تا هدف بعدی';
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
  String get prestigeTitle => 'آمار بردها';

  @override
  String get powerIndexLabel => 'امتیاز اکانت';

  @override
  String get wins3v3 => 'برد ۳v۳';

  @override
  String get winsSolo => 'سولو';

  @override
  String get winsDuo => 'دوئو';

  @override
  String get vaultTitle => 'منابع';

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
  String get syncVaultTitle => 'همگام‌سازی';

  @override
  String get syncVaultDesc =>
      'اطلاعات زنده مستقیماً از API رسمی دریافت می‌شوند.';

  @override
  String get scanScreenshot => 'اسکن اسکرین‌شات';

  @override
  String get saveResources => 'ذخیره';

  @override
  String get rustAiInsightTitle => 'اولویت بعدی آپگرید';

  @override
  String get easyPushLabel => 'آسان‌ترین پوش کاپ';

  @override
  String get topUpgradeLabel => 'اولویت مکس کردن';

  @override
  String get openFullAiAnalysis => 'تحلیل کامل با مربی هوشمند';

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
  String get rustUpgradeScore => 'امتیاز اولویت ارتقا';

  @override
  String get costToPower11 => 'هزینه تا پاور ۱۱';

  @override
  String get pushPotential => 'پتانسیل پوش کاپ';

  @override
  String get askAiAboutBrawler => 'تحلیل این براولر با مربی هوشمند';

  @override
  String get activeSeasonBadge => 'سیزن فعال';

  @override
  String get seasonEndsIn => 'زمان باقی‌مانده تا پایان سیزن';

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
  String get aiCoachTitle => 'مربی هوشمند براول استارز';

  @override
  String aiConnectedStatus(String tag, String trophies) {
    return '$tag • $trophies کاپ';
  }

  @override
  String get aiWelcomeMessage =>
      'سلام! آمار زنده اکانت و تاریخچه بازی‌های اخیرت آماده‌ست. از دکمه‌های سریع پایین استفاده کن یا هر سوالی درباره بتل‌لاگ، مپ‌های الان، بیلد براولرها و اولویت مکس کردن داری بپرس.';

  @override
  String get aiPromptAudit => 'مقایسه دو براولر برتر من';

  @override
  String get aiPromptGems => 'بررسی وضعیت کاپ من';

  @override
  String get aiPromptPower11 => 'کدوم براولر رو بعدی مکس کنم؟';

  @override
  String get aiPromptSeason => 'بهترین تیم برای مپ‌های الان';

  @override
  String get aiPromptBattleLog => 'تحلیل بتل‌لاگ واقعی من';

  @override
  String get aiPromptPushForecast => 'بهترین گزینه برای پوش سریع';

  @override
  String get aiInputHint => 'سوال خود را بنویسید...';

  @override
  String get aiToolExecuting => 'در حال بررسی آمار زنده...';

  @override
  String get aiOfflineNotice =>
      'خطا در ارتباط با سرور. اتصال اینترنت را بررسی کنید.';

  @override
  String get settingsTitle => 'تنظیمات و درباره';

  @override
  String get preferencesGroup => 'ترجیحات اپلیکیشن';

  @override
  String get languageLabel => 'زبان اپلیکیشن';

  @override
  String get persianLabel => 'فارسی (RTL)';

  @override
  String get englishLabel => 'English (LTR)';

  @override
  String get hapticsAndRefreshLabel => 'لرزش دقیق و نرخ ۱۲۰ هرتز';

  @override
  String get hapticsAndRefreshSub =>
      'تجربه روان‌تر و حداکثر نرخ نوسازی نمایشگر';

  @override
  String get playerTagManagerLabel => 'مدیریت تگ اکانت';

  @override
  String get switchTagAction => 'تغییر تگ';

  @override
  String get clearCacheAction => 'پاک‌سازی حافظه موقت';

  @override
  String get cacheClearedToast => 'حافظه موقت پاک شد.';

  @override
  String get aboutDeveloperTitle => 'توسعه‌دهنده و معمار اصلی';

  @override
  String get developerName => 'حسین حمیدی';

  @override
  String get developerRole => 'Lead Developer & Architect';

  @override
  String get developerBio =>
      'توسعه‌دهنده ۱۶ ساله اندروید و علاقه‌مند به هوش مصنوعی از ایران؛ سازنده ابزارها و اپلیکیشن‌های هوشمند نسل جدید.';

  @override
  String get techStackTitle => 'فناوری‌های به‌کاررفته';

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
  String get demoDataBadge => 'پیش‌نمایش';

  @override
  String get liveApiBadge => 'زنده';

  @override
  String get visionAnalyzing => 'در حال بررسی تصویر...';

  @override
  String get pyIntelTitle => 'تحلیل عملکرد اخیر';

  @override
  String get pySourceLive => 'داده زنده';

  @override
  String get pySourceKv => 'آمار واقعی ذخیره';

  @override
  String get pySourceFallback => 'تحلیل زنده';

  @override
  String get pyRecentWr => 'وین‌ریت اخیر';

  @override
  String get pyStreakLabel => 'روند فعلی';

  @override
  String get pyTiltLockedIn => 'آماده';

  @override
  String get pyTiltStable => 'متعادل';

  @override
  String get pyTiltWarning => 'هشدار افت';

  @override
  String get pyTiltHigh => 'ریسک تیلت';

  @override
  String get pyNemesisAlert => 'سخت‌ترین حریف اخیر';

  @override
  String get pyCounterPick => 'پیشنهاد مقابله P11';

  @override
  String pyPushForecastLabel(String matches, String target, String hours) {
    return '$matches بازی تا $target کاپ (~$hours ساعت)';
  }

  @override
  String get pySheetTitle => 'گزارش عملکرد واقعی اخیر';

  @override
  String get pyModeMasteryTitle => 'عملکرد بر اساس مود';

  @override
  String get pyTopNemesisTitle => 'براولرهایی که بیشترین باخت مقابلشان داشتی';

  @override
  String get pyHighVelocityTitle => 'بهترین براولرها برای پوش سریع';

  @override
  String get pyEconomyRoiTitle => 'پیشنهادهای کلیدی';

  @override
  String get techStackTitle5 => 'زیرساخت اپلیکیشن';

  @override
  String get pythonStackTitle => 'تحلیل پیشرفته';

  @override
  String get pythonStackDesc =>
      'بررسی آماری تاریخچه واقعی مسابقات و پیشنهاد ترکیب تیم';
}
