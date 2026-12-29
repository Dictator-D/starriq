import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fa.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('fa'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In fa, this message translates to:
  /// **'StarrIQ'**
  String get appTitle;

  /// No description provided for @onboardingHeadline.
  ///
  /// In fa, this message translates to:
  /// **'همراه تاکتیکی براول استارز'**
  String get onboardingHeadline;

  /// No description provided for @onboardingSubtitle.
  ///
  /// In fa, this message translates to:
  /// **'پلیر آیدی خود را وارد کنید تا آمار زنده، تحلیل مسابقات، مسیر پیشرفت و مربی هوشمند StarrIQ آماده شوند.'**
  String get onboardingSubtitle;

  /// No description provided for @playerTagLabel.
  ///
  /// In fa, this message translates to:
  /// **'پلیر آیدی'**
  String get playerTagLabel;

  /// No description provided for @playerTagPlaceholder.
  ///
  /// In fa, this message translates to:
  /// **'پلیر آیدی خود را وارد کنید'**
  String get playerTagPlaceholder;

  /// No description provided for @connectAccount.
  ///
  /// In fa, this message translates to:
  /// **'اتصال به اکانت'**
  String get connectAccount;

  /// No description provided for @pasteTag.
  ///
  /// In fa, this message translates to:
  /// **'چسباندن'**
  String get pasteTag;

  /// No description provided for @syncStepProfile.
  ///
  /// In fa, this message translates to:
  /// **'دریافت آمار زنده پروفایل'**
  String get syncStepProfile;

  /// No description provided for @syncStepRoster.
  ///
  /// In fa, this message translates to:
  /// **'بررسی تاریخچه مسابقات و براولرها'**
  String get syncStepRoster;

  /// No description provided for @syncStepCoach.
  ///
  /// In fa, this message translates to:
  /// **'آماده‌سازی هوش تاکتیکی StarrIQ'**
  String get syncStepCoach;

  /// No description provided for @navDashboard.
  ///
  /// In fa, this message translates to:
  /// **'خانه'**
  String get navDashboard;

  /// No description provided for @navHub.
  ///
  /// In fa, this message translates to:
  /// **'کاوش'**
  String get navHub;

  /// No description provided for @navBrawlers.
  ///
  /// In fa, this message translates to:
  /// **'براولرها'**
  String get navBrawlers;

  /// No description provided for @navCoach.
  ///
  /// In fa, this message translates to:
  /// **'StarrIQ'**
  String get navCoach;

  /// No description provided for @navNews.
  ///
  /// In fa, this message translates to:
  /// **'اخبار'**
  String get navNews;

  /// No description provided for @navProfile.
  ///
  /// In fa, this message translates to:
  /// **'پروفایل'**
  String get navProfile;

  /// No description provided for @navSettings.
  ///
  /// In fa, this message translates to:
  /// **'پروفایل'**
  String get navSettings;

  /// No description provided for @rankedTitle.
  ///
  /// In fa, this message translates to:
  /// **'رنکد'**
  String get rankedTitle;

  /// No description provided for @rankedCurrent.
  ///
  /// In fa, this message translates to:
  /// **'فعلی'**
  String get rankedCurrent;

  /// No description provided for @rankedPeak.
  ///
  /// In fa, this message translates to:
  /// **'اوج'**
  String get rankedPeak;

  /// No description provided for @fameTitle.
  ///
  /// In fa, this message translates to:
  /// **'فیم'**
  String get fameTitle;

  /// No description provided for @prestigeTitle.
  ///
  /// In fa, this message translates to:
  /// **'پرستیژ'**
  String get prestigeTitle;

  /// No description provided for @recordsTitle.
  ///
  /// In fa, this message translates to:
  /// **'رکوردها و پرستیژ'**
  String get recordsTitle;

  /// No description provided for @victories3v3.
  ///
  /// In fa, this message translates to:
  /// **'۳v۳'**
  String get victories3v3;

  /// No description provided for @victoriesSolo.
  ///
  /// In fa, this message translates to:
  /// **'سولو'**
  String get victoriesSolo;

  /// No description provided for @victoriesDuo.
  ///
  /// In fa, this message translates to:
  /// **'دوئو'**
  String get victoriesDuo;

  /// No description provided for @powerIndexTitle.
  ///
  /// In fa, this message translates to:
  /// **'قدرت کلی اکانت'**
  String get powerIndexTitle;

  /// No description provided for @resourcesButton.
  ///
  /// In fa, this message translates to:
  /// **'منابع'**
  String get resourcesButton;

  /// No description provided for @resourcesSheetTitle.
  ///
  /// In fa, this message translates to:
  /// **'مدیریت منابع و فروشگاه'**
  String get resourcesSheetTitle;

  /// No description provided for @resourcesSubtitle.
  ///
  /// In fa, this message translates to:
  /// **'مقادیر واقعی سکه، جم، پاور پوینت و بلینگ را ثبت یا اسکرین‌شات را اسکن کنید.'**
  String get resourcesSubtitle;

  /// No description provided for @resourcesEmptyHint.
  ///
  /// In fa, this message translates to:
  /// **'هنوز منبعی ثبت نشده است.'**
  String get resourcesEmptyHint;

  /// No description provided for @resourcesScanScreenshot.
  ///
  /// In fa, this message translates to:
  /// **'خواندن از اسکرین‌شات'**
  String get resourcesScanScreenshot;

  /// No description provided for @resourcesSave.
  ///
  /// In fa, this message translates to:
  /// **'ذخیره منابع'**
  String get resourcesSave;

  /// No description provided for @resourcesAnalyzeWithCoach.
  ///
  /// In fa, this message translates to:
  /// **'تحلیل بودجه آپگرید با StarrIQ'**
  String get resourcesAnalyzeWithCoach;

  /// No description provided for @trophyRoadTitle.
  ///
  /// In fa, this message translates to:
  /// **'تروفی رود'**
  String get trophyRoadTitle;

  /// No description provided for @trophyRoadNext.
  ///
  /// In fa, this message translates to:
  /// **'هدف بعدی'**
  String get trophyRoadNext;

  /// No description provided for @trophyRoadPrev.
  ///
  /// In fa, this message translates to:
  /// **'مرحله قبل'**
  String get trophyRoadPrev;

  /// No description provided for @trophyRoadLeft.
  ///
  /// In fa, this message translates to:
  /// **'{count} کاپ باقی‌مانده'**
  String trophyRoadLeft(String count);

  /// No description provided for @starrRoadTitle.
  ///
  /// In fa, this message translates to:
  /// **'براولر بلست'**
  String get starrRoadTitle;

  /// No description provided for @brawlerBlastTitle.
  ///
  /// In fa, this message translates to:
  /// **'براولر بلست'**
  String get brawlerBlastTitle;

  /// No description provided for @mapsTitle.
  ///
  /// In fa, this message translates to:
  /// **'مپ‌های فعال'**
  String get mapsTitle;

  /// No description provided for @nextUpgradeTitle.
  ///
  /// In fa, this message translates to:
  /// **'اولویت هوشمند ارتقا'**
  String get nextUpgradeTitle;

  /// No description provided for @recentPerformanceTitle.
  ///
  /// In fa, this message translates to:
  /// **'تحلیل عملکرد اخیر'**
  String get recentPerformanceTitle;

  /// No description provided for @sendToCoach.
  ///
  /// In fa, this message translates to:
  /// **'ارسال به مربی StarrIQ'**
  String get sendToCoach;

  /// No description provided for @analyzeWithCoach.
  ///
  /// In fa, this message translates to:
  /// **'تحلیل با StarrIQ'**
  String get analyzeWithCoach;

  /// No description provided for @statsHubTitle.
  ///
  /// In fa, this message translates to:
  /// **'آمار و نمودارها'**
  String get statsHubTitle;

  /// No description provided for @statsHubAction.
  ///
  /// In fa, this message translates to:
  /// **'مشاهده آمار و نمودارها'**
  String get statsHubAction;

  /// No description provided for @exportStudioTitle.
  ///
  /// In fa, this message translates to:
  /// **'استودیو گزارش و اشتراک'**
  String get exportStudioTitle;

  /// No description provided for @scamShieldTitle.
  ///
  /// In fa, this message translates to:
  /// **'سپر لینک و QR'**
  String get scamShieldTitle;

  /// No description provided for @chartTrophyTrend.
  ///
  /// In fa, this message translates to:
  /// **'روند کاپ'**
  String get chartTrophyTrend;

  /// No description provided for @chartPowerDist.
  ///
  /// In fa, this message translates to:
  /// **'توزیع پاور'**
  String get chartPowerDist;

  /// No description provided for @chartModeWinRate.
  ///
  /// In fa, this message translates to:
  /// **'وین‌ریت مودها'**
  String get chartModeWinRate;

  /// No description provided for @chartPrestigeProx.
  ///
  /// In fa, this message translates to:
  /// **'نزدیک‌ترین‌ها به ۱,۰۰۰'**
  String get chartPrestigeProx;

  /// No description provided for @chartBalanceShift.
  ///
  /// In fa, this message translates to:
  /// **'تغییرات بالانس سیزن'**
  String get chartBalanceShift;

  /// No description provided for @searchBrawlersHint.
  ///
  /// In fa, this message translates to:
  /// **'جستجوی براولر...'**
  String get searchBrawlersHint;

  /// No description provided for @filterAll.
  ///
  /// In fa, this message translates to:
  /// **'همه'**
  String get filterAll;

  /// No description provided for @filterPower11.
  ///
  /// In fa, this message translates to:
  /// **'پاور ۱۱'**
  String get filterPower11;

  /// No description provided for @filterHypercharged.
  ///
  /// In fa, this message translates to:
  /// **'هایپرشارژ'**
  String get filterHypercharged;

  /// No description provided for @filterUpgradePriority.
  ///
  /// In fa, this message translates to:
  /// **'اولویت ارتقا'**
  String get filterUpgradePriority;

  /// No description provided for @filterHighestTrophies.
  ///
  /// In fa, this message translates to:
  /// **'بیشترین کاپ'**
  String get filterHighestTrophies;

  /// No description provided for @filterEasyPush.
  ///
  /// In fa, this message translates to:
  /// **'پوش سریع'**
  String get filterEasyPush;

  /// No description provided for @equipmentStarPowers.
  ///
  /// In fa, this message translates to:
  /// **'استار پاورها'**
  String get equipmentStarPowers;

  /// No description provided for @equipmentGadgets.
  ///
  /// In fa, this message translates to:
  /// **'گجت‌ها'**
  String get equipmentGadgets;

  /// No description provided for @equipmentGears.
  ///
  /// In fa, this message translates to:
  /// **'گیرها'**
  String get equipmentGears;

  /// No description provided for @upgradeScoreLabel.
  ///
  /// In fa, this message translates to:
  /// **'امتیاز اولویت ارتقا'**
  String get upgradeScoreLabel;

  /// No description provided for @coinsNeeded.
  ///
  /// In fa, this message translates to:
  /// **'سکه موردنیاز'**
  String get coinsNeeded;

  /// No description provided for @ppNeeded.
  ///
  /// In fa, this message translates to:
  /// **'پاورپوینت موردنیاز'**
  String get ppNeeded;

  /// No description provided for @seasonActiveBadge.
  ///
  /// In fa, this message translates to:
  /// **'سیزن فعال'**
  String get seasonActiveBadge;

  /// No description provided for @seasonCountdownLabel.
  ///
  /// In fa, this message translates to:
  /// **'زمان باقی‌مانده'**
  String get seasonCountdownLabel;

  /// No description provided for @newsTitle.
  ///
  /// In fa, this message translates to:
  /// **'اخبار و کامیونیتی'**
  String get newsTitle;

  /// No description provided for @newsFilterAll.
  ///
  /// In fa, this message translates to:
  /// **'همه'**
  String get newsFilterAll;

  /// No description provided for @newsFilterOfficial.
  ///
  /// In fa, this message translates to:
  /// **'رسمی'**
  String get newsFilterOfficial;

  /// No description provided for @newsFilterBalance.
  ///
  /// In fa, this message translates to:
  /// **'متا و بالانس'**
  String get newsFilterBalance;

  /// No description provided for @newsFilterEarlyAccess.
  ///
  /// In fa, this message translates to:
  /// **'زودهنگام'**
  String get newsFilterEarlyAccess;

  /// No description provided for @newsFilterRumor.
  ///
  /// In fa, this message translates to:
  /// **'شایعه و لیک'**
  String get newsFilterRumor;

  /// No description provided for @newsImpactPrompt.
  ///
  /// In fa, this message translates to:
  /// **'تحلیل تاثیر این خبر روی اکانت من'**
  String get newsImpactPrompt;

  /// No description provided for @clubHubTitle.
  ///
  /// In fa, this message translates to:
  /// **'کلاب و هم‌تیمی‌ها'**
  String get clubHubTitle;

  /// No description provided for @communityFeedTitle.
  ///
  /// In fa, this message translates to:
  /// **'چت و شبکه اجتماعی کامیونیتی'**
  String get communityFeedTitle;

  /// No description provided for @comingSoonBadge.
  ///
  /// In fa, this message translates to:
  /// **'به‌زودی'**
  String get comingSoonBadge;

  /// No description provided for @comingSoonDesc.
  ///
  /// In fa, this message translates to:
  /// **'این بخش در نسخه‌های بعدی به سرور اختصاصی StarrIQ متصل خواهد شد.'**
  String get comingSoonDesc;

  /// No description provided for @coachTitle.
  ///
  /// In fa, this message translates to:
  /// **'هوش تاکتیکی StarrIQ'**
  String get coachTitle;

  /// No description provided for @coachWelcome.
  ///
  /// In fa, this message translates to:
  /// **'سلام رفیق! آمار زنده اکانت، بتل‌لاگ، مپ‌های فعال و منابع ثبت‌شده‌ات جلو رومه. هر چی تو سرته بپرس!'**
  String get coachWelcome;

  /// No description provided for @coachInputPlaceholder.
  ///
  /// In fa, this message translates to:
  /// **'چی تو سرته؟ بپرس...'**
  String get coachInputPlaceholder;

  /// No description provided for @coachQuickToggle.
  ///
  /// In fa, this message translates to:
  /// **'پیشنهادها'**
  String get coachQuickToggle;

  /// No description provided for @coachHistoryTitle.
  ///
  /// In fa, this message translates to:
  /// **'تاریخچه گفتگوها'**
  String get coachHistoryTitle;

  /// No description provided for @coachNewChat.
  ///
  /// In fa, this message translates to:
  /// **'گفتگوی جدید'**
  String get coachNewChat;

  /// No description provided for @coachReasoningTitle.
  ///
  /// In fa, this message translates to:
  /// **'مسیر بررسی تاکتیکی'**
  String get coachReasoningTitle;

  /// No description provided for @chipPrestigePath.
  ///
  /// In fa, this message translates to:
  /// **'کدوم براولر سریع‌تر پرستیژ می‌گیره؟'**
  String get chipPrestigePath;

  /// No description provided for @chipBattleLog.
  ///
  /// In fa, this message translates to:
  /// **'بتل‌لاگمو رو بزن و تحلیل کن'**
  String get chipBattleLog;

  /// No description provided for @chipActiveMaps.
  ///
  /// In fa, this message translates to:
  /// **'بهترین تیم مپ‌های الان'**
  String get chipActiveMaps;

  /// No description provided for @chipNextMax.
  ///
  /// In fa, this message translates to:
  /// **'کدوم براولر رو بعدی مکس کنم؟'**
  String get chipNextMax;

  /// No description provided for @profileTitle.
  ///
  /// In fa, this message translates to:
  /// **'پروفایل بازیکن'**
  String get profileTitle;

  /// No description provided for @shareStatCard.
  ///
  /// In fa, this message translates to:
  /// **'استودیو گزارش و اشتراک'**
  String get shareStatCard;

  /// No description provided for @memoryTitle.
  ///
  /// In fa, this message translates to:
  /// **'حافظه شخصی StarrIQ'**
  String get memoryTitle;

  /// No description provided for @memorySubtitle.
  ///
  /// In fa, this message translates to:
  /// **'اهداف پوش، مودهای محبوب، براولرهای نامحبوب و لحن مربی.'**
  String get memorySubtitle;

  /// No description provided for @memoryGoalLabel.
  ///
  /// In fa, this message translates to:
  /// **'هدف فعلی کاپ یا پرستیژ'**
  String get memoryGoalLabel;

  /// No description provided for @memoryModesLabel.
  ///
  /// In fa, this message translates to:
  /// **'مودهای موردعلاقه (با ویرگول)'**
  String get memoryModesLabel;

  /// No description provided for @memoryBrawlersLabel.
  ///
  /// In fa, this message translates to:
  /// **'براولرهای محبوب (با ویرگول)'**
  String get memoryBrawlersLabel;

  /// No description provided for @memoryDislikedLabel.
  ///
  /// In fa, this message translates to:
  /// **'براولرهایی که دوست نداری (با ویرگول)'**
  String get memoryDislikedLabel;

  /// No description provided for @memoryNotesLabel.
  ///
  /// In fa, this message translates to:
  /// **'یادداشت شخصی'**
  String get memoryNotesLabel;

  /// No description provided for @memorySave.
  ///
  /// In fa, this message translates to:
  /// **'ذخیره حافظه'**
  String get memorySave;

  /// No description provided for @preferencesTitle.
  ///
  /// In fa, this message translates to:
  /// **'تنظیمات'**
  String get preferencesTitle;

  /// No description provided for @languageSetting.
  ///
  /// In fa, this message translates to:
  /// **'زبان برنامه'**
  String get languageSetting;

  /// No description provided for @themeSetting.
  ///
  /// In fa, this message translates to:
  /// **'پوسته روشن (Porcelain)'**
  String get themeSetting;

  /// No description provided for @aiToneSetting.
  ///
  /// In fa, this message translates to:
  /// **'لحن مربی'**
  String get aiToneSetting;

  /// No description provided for @hapticsSetting.
  ///
  /// In fa, this message translates to:
  /// **'بازخورد لمسی و نمایشگر ۱۲۰ هرتز'**
  String get hapticsSetting;

  /// No description provided for @switchTag.
  ///
  /// In fa, this message translates to:
  /// **'تغییر پلیر آیدی'**
  String get switchTag;

  /// No description provided for @clearCache.
  ///
  /// In fa, this message translates to:
  /// **'پاک‌سازی کش و تاریخچه'**
  String get clearCache;

  /// No description provided for @cacheCleared.
  ///
  /// In fa, this message translates to:
  /// **'کش و تاریخچه با موفقیت پاک شد.'**
  String get cacheCleared;

  /// No description provided for @versionLabel.
  ///
  /// In fa, this message translates to:
  /// **'نسخه 1.3.1'**
  String get versionLabel;

  /// No description provided for @coins.
  ///
  /// In fa, this message translates to:
  /// **'سکه'**
  String get coins;

  /// No description provided for @gems.
  ///
  /// In fa, this message translates to:
  /// **'جم'**
  String get gems;

  /// No description provided for @powerPoints.
  ///
  /// In fa, this message translates to:
  /// **'پاورپوینت'**
  String get powerPoints;

  /// No description provided for @bling.
  ///
  /// In fa, this message translates to:
  /// **'بلینگ'**
  String get bling;

  /// No description provided for @statusOwned.
  ///
  /// In fa, this message translates to:
  /// **'دارید'**
  String get statusOwned;

  /// No description provided for @statusMissing.
  ///
  /// In fa, this message translates to:
  /// **'ندارید'**
  String get statusMissing;

  /// No description provided for @newBadge.
  ///
  /// In fa, this message translates to:
  /// **'جدید'**
  String get newBadge;

  /// No description provided for @upcomingBadge.
  ///
  /// In fa, this message translates to:
  /// **'به‌زودی'**
  String get upcomingBadge;

  /// No description provided for @earlyAccessBadge.
  ///
  /// In fa, this message translates to:
  /// **'زودهنگام'**
  String get earlyAccessBadge;

  /// No description provided for @cancel.
  ///
  /// In fa, this message translates to:
  /// **'انصراف'**
  String get cancel;

  /// No description provided for @close.
  ///
  /// In fa, this message translates to:
  /// **'بستن'**
  String get close;

  /// No description provided for @confirm.
  ///
  /// In fa, this message translates to:
  /// **'تأیید'**
  String get confirm;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fa'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fa':
      return AppLocalizationsFa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
