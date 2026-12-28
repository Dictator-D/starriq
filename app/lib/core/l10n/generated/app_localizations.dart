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

  /// No description provided for @appName.
  ///
  /// In fa, this message translates to:
  /// **'StarrIQ'**
  String get appName;

  /// No description provided for @onboardingHeadline.
  ///
  /// In fa, this message translates to:
  /// **'تحلیل‌گر و مربی هوشمند براول استارز'**
  String get onboardingHeadline;

  /// No description provided for @onboardingSubtitle.
  ///
  /// In fa, this message translates to:
  /// **'تگ اکانت خود را وارد کنید تا آمار زنده، تاریخچه واقعی مسابقات، اولویت ارتقا و مربی هوشمند آماده شوند.'**
  String get onboardingSubtitle;

  /// No description provided for @playerTagLabel.
  ///
  /// In fa, this message translates to:
  /// **'تگ بازیکن'**
  String get playerTagLabel;

  /// No description provided for @playerTagPlaceholder.
  ///
  /// In fa, this message translates to:
  /// **'مثلاً QVCY99CCJ'**
  String get playerTagPlaceholder;

  /// No description provided for @playerTagInvalid.
  ///
  /// In fa, this message translates to:
  /// **'تگ معتبر نیست (فقط کاراکترهای 0289PYLQGRJCUV مجازند)'**
  String get playerTagInvalid;

  /// No description provided for @playerTagHintO.
  ///
  /// In fa, this message translates to:
  /// **'حرف O به‌صورت خودکار به عدد 0 تبدیل می‌شود.'**
  String get playerTagHintO;

  /// No description provided for @connectAccount.
  ///
  /// In fa, this message translates to:
  /// **'اتصال زنده به اکانت'**
  String get connectAccount;

  /// No description provided for @previewDemoMode.
  ///
  /// In fa, this message translates to:
  /// **'مشاهده نسخه پیش‌نمایش'**
  String get previewDemoMode;

  /// No description provided for @syncStepProfile.
  ///
  /// In fa, this message translates to:
  /// **'دریافت آمار زنده پروفایل'**
  String get syncStepProfile;

  /// No description provided for @syncStepRust.
  ///
  /// In fa, this message translates to:
  /// **'بررسی تاریخچه مسابقات و براولرها'**
  String get syncStepRust;

  /// No description provided for @syncStepAi.
  ///
  /// In fa, this message translates to:
  /// **'آماده‌سازی مربی هوشمند'**
  String get syncStepAi;

  /// No description provided for @navDashboard.
  ///
  /// In fa, this message translates to:
  /// **'داشبورد'**
  String get navDashboard;

  /// No description provided for @navBrawlers.
  ///
  /// In fa, this message translates to:
  /// **'براولرها'**
  String get navBrawlers;

  /// No description provided for @navAiCoach.
  ///
  /// In fa, this message translates to:
  /// **'مربی AI'**
  String get navAiCoach;

  /// No description provided for @navSeason.
  ///
  /// In fa, this message translates to:
  /// **'سیزن'**
  String get navSeason;

  /// No description provided for @navSettings.
  ///
  /// In fa, this message translates to:
  /// **'تنظیمات'**
  String get navSettings;

  /// No description provided for @battleCardTitle.
  ///
  /// In fa, this message translates to:
  /// **'پروفایل بازیکن'**
  String get battleCardTitle;

  /// No description provided for @battleCardEditHint.
  ///
  /// In fa, this message translates to:
  /// **'آمار زنده از سرور رسمی بازی'**
  String get battleCardEditHint;

  /// No description provided for @trophyRoad.
  ///
  /// In fa, this message translates to:
  /// **'مسیر کاپ'**
  String get trophyRoad;

  /// No description provided for @highestTrophies.
  ///
  /// In fa, this message translates to:
  /// **'بیشترین کاپ'**
  String get highestTrophies;

  /// No description provided for @trophiesToNextReward.
  ///
  /// In fa, this message translates to:
  /// **'{count} کاپ تا هدف بعدی'**
  String trophiesToNextReward(String count);

  /// No description provided for @trophiesTo100k.
  ///
  /// In fa, this message translates to:
  /// **'{count} کاپ تا ۱۰۰,۰۰۰'**
  String trophiesTo100k(String count);

  /// No description provided for @rankedTitle.
  ///
  /// In fa, this message translates to:
  /// **'رنکد'**
  String get rankedTitle;

  /// No description provided for @rankedHighest.
  ///
  /// In fa, this message translates to:
  /// **'بالاترین'**
  String get rankedHighest;

  /// No description provided for @prestigeTitle.
  ///
  /// In fa, this message translates to:
  /// **'آمار بردها'**
  String get prestigeTitle;

  /// No description provided for @powerIndexLabel.
  ///
  /// In fa, this message translates to:
  /// **'امتیاز اکانت'**
  String get powerIndexLabel;

  /// No description provided for @wins3v3.
  ///
  /// In fa, this message translates to:
  /// **'برد ۳v۳'**
  String get wins3v3;

  /// No description provided for @winsSolo.
  ///
  /// In fa, this message translates to:
  /// **'سولو'**
  String get winsSolo;

  /// No description provided for @winsDuo.
  ///
  /// In fa, this message translates to:
  /// **'دوئو'**
  String get winsDuo;

  /// No description provided for @vaultTitle.
  ///
  /// In fa, this message translates to:
  /// **'منابع'**
  String get vaultTitle;

  /// No description provided for @gemsLabel.
  ///
  /// In fa, this message translates to:
  /// **'جم'**
  String get gemsLabel;

  /// No description provided for @coinsLabel.
  ///
  /// In fa, this message translates to:
  /// **'سکه'**
  String get coinsLabel;

  /// No description provided for @powerPointsLabel.
  ///
  /// In fa, this message translates to:
  /// **'پاور پوینت'**
  String get powerPointsLabel;

  /// No description provided for @blingLabel.
  ///
  /// In fa, this message translates to:
  /// **'بلینگ'**
  String get blingLabel;

  /// No description provided for @syncVault.
  ///
  /// In fa, this message translates to:
  /// **'همگام‌سازی'**
  String get syncVault;

  /// No description provided for @syncVaultTitle.
  ///
  /// In fa, this message translates to:
  /// **'همگام‌سازی'**
  String get syncVaultTitle;

  /// No description provided for @syncVaultDesc.
  ///
  /// In fa, this message translates to:
  /// **'اطلاعات زنده مستقیماً از API رسمی دریافت می‌شوند.'**
  String get syncVaultDesc;

  /// No description provided for @scanScreenshot.
  ///
  /// In fa, this message translates to:
  /// **'اسکن اسکرین‌شات'**
  String get scanScreenshot;

  /// No description provided for @saveResources.
  ///
  /// In fa, this message translates to:
  /// **'ذخیره'**
  String get saveResources;

  /// No description provided for @rustAiInsightTitle.
  ///
  /// In fa, this message translates to:
  /// **'اولویت بعدی آپگرید'**
  String get rustAiInsightTitle;

  /// No description provided for @easyPushLabel.
  ///
  /// In fa, this message translates to:
  /// **'آسان‌ترین پوش کاپ'**
  String get easyPushLabel;

  /// No description provided for @topUpgradeLabel.
  ///
  /// In fa, this message translates to:
  /// **'اولویت مکس کردن'**
  String get topUpgradeLabel;

  /// No description provided for @openFullAiAnalysis.
  ///
  /// In fa, this message translates to:
  /// **'تحلیل کامل با مربی هوشمند'**
  String get openFullAiAnalysis;

  /// No description provided for @searchBrawlersHint.
  ///
  /// In fa, this message translates to:
  /// **'جستجوی براولر (فارسی یا انگلیسی)...'**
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
  /// **'پوش آسان'**
  String get filterEasyPush;

  /// No description provided for @starPowersLabel.
  ///
  /// In fa, this message translates to:
  /// **'استار پاورها'**
  String get starPowersLabel;

  /// No description provided for @gadgetsLabel.
  ///
  /// In fa, this message translates to:
  /// **'گجت‌ها'**
  String get gadgetsLabel;

  /// No description provided for @gearsLabel.
  ///
  /// In fa, this message translates to:
  /// **'گیرها'**
  String get gearsLabel;

  /// No description provided for @hyperchargeLabel.
  ///
  /// In fa, this message translates to:
  /// **'هایپرشارژ'**
  String get hyperchargeLabel;

  /// No description provided for @ownedLabel.
  ///
  /// In fa, this message translates to:
  /// **'فعال'**
  String get ownedLabel;

  /// No description provided for @missingLabel.
  ///
  /// In fa, this message translates to:
  /// **'قفل'**
  String get missingLabel;

  /// No description provided for @rustUpgradeScore.
  ///
  /// In fa, this message translates to:
  /// **'امتیاز اولویت ارتقا'**
  String get rustUpgradeScore;

  /// No description provided for @costToPower11.
  ///
  /// In fa, this message translates to:
  /// **'هزینه تا پاور ۱۱'**
  String get costToPower11;

  /// No description provided for @pushPotential.
  ///
  /// In fa, this message translates to:
  /// **'پتانسیل پوش کاپ'**
  String get pushPotential;

  /// No description provided for @askAiAboutBrawler.
  ///
  /// In fa, this message translates to:
  /// **'تحلیل این براولر با مربی هوشمند'**
  String get askAiAboutBrawler;

  /// No description provided for @activeSeasonBadge.
  ///
  /// In fa, this message translates to:
  /// **'سیزن فعال'**
  String get activeSeasonBadge;

  /// No description provided for @seasonEndsIn.
  ///
  /// In fa, this message translates to:
  /// **'زمان باقی‌مانده تا پایان سیزن'**
  String get seasonEndsIn;

  /// No description provided for @seasonRewardsTitle.
  ///
  /// In fa, this message translates to:
  /// **'جوایز کلیدی سیزن'**
  String get seasonRewardsTitle;

  /// No description provided for @newAndUpcomingTitle.
  ///
  /// In fa, this message translates to:
  /// **'براولرهای جدید و آینده'**
  String get newAndUpcomingTitle;

  /// No description provided for @activeMapsMetaTitle.
  ///
  /// In fa, this message translates to:
  /// **'مپ‌های فعال و متای زنده'**
  String get activeMapsMetaTitle;

  /// No description provided for @brawlerNewBadge.
  ///
  /// In fa, this message translates to:
  /// **'جدید'**
  String get brawlerNewBadge;

  /// No description provided for @brawlerUpcomingBadge.
  ///
  /// In fa, this message translates to:
  /// **'به‌زودی'**
  String get brawlerUpcomingBadge;

  /// No description provided for @brawlerOwnedP11.
  ///
  /// In fa, this message translates to:
  /// **'آماده در اکانت (پاور ۱۱)'**
  String get brawlerOwnedP11;

  /// No description provided for @aiCoachTitle.
  ///
  /// In fa, this message translates to:
  /// **'مربی هوشمند براول استارز'**
  String get aiCoachTitle;

  /// No description provided for @aiConnectedStatus.
  ///
  /// In fa, this message translates to:
  /// **'{tag} • {trophies} کاپ'**
  String aiConnectedStatus(String tag, String trophies);

  /// No description provided for @aiWelcomeMessage.
  ///
  /// In fa, this message translates to:
  /// **'سلام! آمار زنده اکانت و تاریخچه بازی‌های اخیرت آماده‌ست. از دکمه‌های سریع پایین استفاده کن یا هر سوالی درباره بتل‌لاگ، مپ‌های الان، بیلد براولرها و اولویت مکس کردن داری بپرس.'**
  String get aiWelcomeMessage;

  /// No description provided for @aiPromptAudit.
  ///
  /// In fa, this message translates to:
  /// **'مقایسه دو براولر برتر من'**
  String get aiPromptAudit;

  /// No description provided for @aiPromptGems.
  ///
  /// In fa, this message translates to:
  /// **'بررسی وضعیت کاپ من'**
  String get aiPromptGems;

  /// No description provided for @aiPromptPower11.
  ///
  /// In fa, this message translates to:
  /// **'کدوم براولر رو بعدی مکس کنم؟'**
  String get aiPromptPower11;

  /// No description provided for @aiPromptSeason.
  ///
  /// In fa, this message translates to:
  /// **'بهترین تیم برای مپ‌های الان'**
  String get aiPromptSeason;

  /// No description provided for @aiPromptBattleLog.
  ///
  /// In fa, this message translates to:
  /// **'تحلیل بتل‌لاگ واقعی من'**
  String get aiPromptBattleLog;

  /// No description provided for @aiPromptPushForecast.
  ///
  /// In fa, this message translates to:
  /// **'بهترین گزینه برای پوش سریع'**
  String get aiPromptPushForecast;

  /// No description provided for @aiInputHint.
  ///
  /// In fa, this message translates to:
  /// **'سوال خود را بنویسید...'**
  String get aiInputHint;

  /// No description provided for @aiToolExecuting.
  ///
  /// In fa, this message translates to:
  /// **'در حال بررسی آمار زنده...'**
  String get aiToolExecuting;

  /// No description provided for @aiOfflineNotice.
  ///
  /// In fa, this message translates to:
  /// **'خطا در ارتباط با سرور. اتصال اینترنت را بررسی کنید.'**
  String get aiOfflineNotice;

  /// No description provided for @settingsTitle.
  ///
  /// In fa, this message translates to:
  /// **'تنظیمات و درباره'**
  String get settingsTitle;

  /// No description provided for @preferencesGroup.
  ///
  /// In fa, this message translates to:
  /// **'ترجیحات اپلیکیشن'**
  String get preferencesGroup;

  /// No description provided for @languageLabel.
  ///
  /// In fa, this message translates to:
  /// **'زبان اپلیکیشن'**
  String get languageLabel;

  /// No description provided for @persianLabel.
  ///
  /// In fa, this message translates to:
  /// **'فارسی (RTL)'**
  String get persianLabel;

  /// No description provided for @englishLabel.
  ///
  /// In fa, this message translates to:
  /// **'English (LTR)'**
  String get englishLabel;

  /// No description provided for @hapticsAndRefreshLabel.
  ///
  /// In fa, this message translates to:
  /// **'لرزش دقیق و نرخ ۱۲۰ هرتز'**
  String get hapticsAndRefreshLabel;

  /// No description provided for @hapticsAndRefreshSub.
  ///
  /// In fa, this message translates to:
  /// **'تجربه روان‌تر و حداکثر نرخ نوسازی نمایشگر'**
  String get hapticsAndRefreshSub;

  /// No description provided for @playerTagManagerLabel.
  ///
  /// In fa, this message translates to:
  /// **'مدیریت تگ اکانت'**
  String get playerTagManagerLabel;

  /// No description provided for @switchTagAction.
  ///
  /// In fa, this message translates to:
  /// **'تغییر تگ'**
  String get switchTagAction;

  /// No description provided for @clearCacheAction.
  ///
  /// In fa, this message translates to:
  /// **'پاک‌سازی حافظه موقت'**
  String get clearCacheAction;

  /// No description provided for @cacheClearedToast.
  ///
  /// In fa, this message translates to:
  /// **'حافظه موقت پاک شد.'**
  String get cacheClearedToast;

  /// No description provided for @aboutDeveloperTitle.
  ///
  /// In fa, this message translates to:
  /// **'توسعه‌دهنده و معمار اصلی'**
  String get aboutDeveloperTitle;

  /// No description provided for @developerName.
  ///
  /// In fa, this message translates to:
  /// **'حسین حمیدی'**
  String get developerName;

  /// No description provided for @developerRole.
  ///
  /// In fa, this message translates to:
  /// **'Lead Developer & Architect'**
  String get developerRole;

  /// No description provided for @developerBio.
  ///
  /// In fa, this message translates to:
  /// **'توسعه‌دهنده ۱۶ ساله اندروید و علاقه‌مند به هوش مصنوعی از ایران؛ سازنده ابزارها و اپلیکیشن‌های هوشمند نسل جدید.'**
  String get developerBio;

  /// No description provided for @techStackTitle.
  ///
  /// In fa, this message translates to:
  /// **'فناوری‌های به‌کاررفته'**
  String get techStackTitle;

  /// No description provided for @viewGithubButton.
  ///
  /// In fa, this message translates to:
  /// **'پروفایل GitHub'**
  String get viewGithubButton;

  /// No description provided for @refreshAction.
  ///
  /// In fa, this message translates to:
  /// **'به‌روزرسانی'**
  String get refreshAction;

  /// No description provided for @closeAction.
  ///
  /// In fa, this message translates to:
  /// **'بستن'**
  String get closeAction;

  /// No description provided for @daysShort.
  ///
  /// In fa, this message translates to:
  /// **'روز'**
  String get daysShort;

  /// No description provided for @hoursShort.
  ///
  /// In fa, this message translates to:
  /// **'ساعت'**
  String get hoursShort;

  /// No description provided for @minutesShort.
  ///
  /// In fa, this message translates to:
  /// **'دقیقه'**
  String get minutesShort;

  /// No description provided for @secondsShort.
  ///
  /// In fa, this message translates to:
  /// **'ثانیه'**
  String get secondsShort;

  /// No description provided for @demoDataBadge.
  ///
  /// In fa, this message translates to:
  /// **'پیش‌نمایش'**
  String get demoDataBadge;

  /// No description provided for @liveApiBadge.
  ///
  /// In fa, this message translates to:
  /// **'زنده'**
  String get liveApiBadge;

  /// No description provided for @visionAnalyzing.
  ///
  /// In fa, this message translates to:
  /// **'در حال بررسی تصویر...'**
  String get visionAnalyzing;

  /// No description provided for @pyIntelTitle.
  ///
  /// In fa, this message translates to:
  /// **'تحلیل عملکرد اخیر'**
  String get pyIntelTitle;

  /// No description provided for @pySourceLive.
  ///
  /// In fa, this message translates to:
  /// **'داده زنده'**
  String get pySourceLive;

  /// No description provided for @pySourceKv.
  ///
  /// In fa, this message translates to:
  /// **'آمار واقعی ذخیره'**
  String get pySourceKv;

  /// No description provided for @pySourceFallback.
  ///
  /// In fa, this message translates to:
  /// **'تحلیل زنده'**
  String get pySourceFallback;

  /// No description provided for @pyRecentWr.
  ///
  /// In fa, this message translates to:
  /// **'وین‌ریت اخیر'**
  String get pyRecentWr;

  /// No description provided for @pyStreakLabel.
  ///
  /// In fa, this message translates to:
  /// **'روند فعلی'**
  String get pyStreakLabel;

  /// No description provided for @pyTiltLockedIn.
  ///
  /// In fa, this message translates to:
  /// **'آماده'**
  String get pyTiltLockedIn;

  /// No description provided for @pyTiltStable.
  ///
  /// In fa, this message translates to:
  /// **'متعادل'**
  String get pyTiltStable;

  /// No description provided for @pyTiltWarning.
  ///
  /// In fa, this message translates to:
  /// **'هشدار افت'**
  String get pyTiltWarning;

  /// No description provided for @pyTiltHigh.
  ///
  /// In fa, this message translates to:
  /// **'ریسک تیلت'**
  String get pyTiltHigh;

  /// No description provided for @pyNemesisAlert.
  ///
  /// In fa, this message translates to:
  /// **'سخت‌ترین حریف اخیر'**
  String get pyNemesisAlert;

  /// No description provided for @pyCounterPick.
  ///
  /// In fa, this message translates to:
  /// **'پیشنهاد مقابله P11'**
  String get pyCounterPick;

  /// No description provided for @pyPushForecastLabel.
  ///
  /// In fa, this message translates to:
  /// **'{matches} بازی تا {target} کاپ (~{hours} ساعت)'**
  String pyPushForecastLabel(String matches, String target, String hours);

  /// No description provided for @pySheetTitle.
  ///
  /// In fa, this message translates to:
  /// **'گزارش عملکرد واقعی اخیر'**
  String get pySheetTitle;

  /// No description provided for @pyModeMasteryTitle.
  ///
  /// In fa, this message translates to:
  /// **'عملکرد بر اساس مود'**
  String get pyModeMasteryTitle;

  /// No description provided for @pyTopNemesisTitle.
  ///
  /// In fa, this message translates to:
  /// **'براولرهایی که بیشترین باخت مقابلشان داشتی'**
  String get pyTopNemesisTitle;

  /// No description provided for @pyHighVelocityTitle.
  ///
  /// In fa, this message translates to:
  /// **'بهترین براولرها برای پوش سریع'**
  String get pyHighVelocityTitle;

  /// No description provided for @pyEconomyRoiTitle.
  ///
  /// In fa, this message translates to:
  /// **'پیشنهادهای کلیدی'**
  String get pyEconomyRoiTitle;

  /// No description provided for @techStackTitle5.
  ///
  /// In fa, this message translates to:
  /// **'زیرساخت اپلیکیشن'**
  String get techStackTitle5;

  /// No description provided for @pythonStackTitle.
  ///
  /// In fa, this message translates to:
  /// **'تحلیل پیشرفته'**
  String get pythonStackTitle;

  /// No description provided for @pythonStackDesc.
  ///
  /// In fa, this message translates to:
  /// **'بررسی آماری تاریخچه واقعی مسابقات و پیشنهاد ترکیب تیم'**
  String get pythonStackDesc;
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
