// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'StarrIQ';

  @override
  String get onboardingHeadline => 'Brawl Stars AI Companion & Analytics';

  @override
  String get onboardingSubtitle =>
      'Enter your Player Tag to unlock live stats, your Battle Card mirror, the Rust analytics engine, and Gemini 3.1 Flash-Lite coaching.';

  @override
  String get playerTagLabel => 'Player Tag';

  @override
  String get playerTagPlaceholder => 'e.g. 2PP8Q9L';

  @override
  String get playerTagInvalid =>
      'Invalid tag (allowed characters: 0289PYLQGRJCUV)';

  @override
  String get playerTagHintO =>
      'Letter O is automatically normalized to digit 0.';

  @override
  String get connectAccount => 'Connect Account';

  @override
  String get previewDemoMode => 'Explore Demo Account (Preview Mode)';

  @override
  String get syncStepProfile => 'Fetching profile';

  @override
  String get syncStepRust => 'Running Rust engine';

  @override
  String get syncStepAi => 'Preparing AI context';

  @override
  String get navDashboard => 'Dashboard';

  @override
  String get navBrawlers => 'Brawlers';

  @override
  String get navAiCoach => 'AI Coach';

  @override
  String get navSeason => 'Season';

  @override
  String get navSettings => 'Settings';

  @override
  String get battleCardTitle => 'Battle Card';

  @override
  String get battleCardEditHint => 'Upload screenshot for Gemini Vision sync';

  @override
  String get trophyRoad => 'Trophy Road';

  @override
  String get highestTrophies => 'Highest';

  @override
  String trophiesToNextReward(String count) {
    return '$count trophies to next reward';
  }

  @override
  String trophiesTo100k(String count) {
    return '$count to 100,000';
  }

  @override
  String get rankedTitle => 'Ranked';

  @override
  String get rankedHighest => 'Peak';

  @override
  String get prestigeTitle => 'Prestige & Wins';

  @override
  String get powerIndexLabel => 'Power Index';

  @override
  String get wins3v3 => '3v3 Wins';

  @override
  String get winsSolo => 'Solo';

  @override
  String get winsDuo => 'Duo';

  @override
  String get vaultTitle => 'Resource Vault';

  @override
  String get gemsLabel => 'Gems';

  @override
  String get coinsLabel => 'Coins';

  @override
  String get powerPointsLabel => 'Power Pts';

  @override
  String get blingLabel => 'Bling';

  @override
  String get syncVault => 'Sync';

  @override
  String get syncVaultTitle => 'Sync Gems & Resources';

  @override
  String get syncVaultDesc =>
      'Enter balances manually or scan a lobby screenshot with Gemini 3.1 Flash-Lite Vision.';

  @override
  String get scanScreenshot => 'Scan Screenshot with Gemini';

  @override
  String get saveResources => 'Save Balances';

  @override
  String get rustAiInsightTitle => 'Rust Engine + AI Insight';

  @override
  String get easyPushLabel => 'Easiest Trophy Push';

  @override
  String get topUpgradeLabel => 'Next Power 11 Priority';

  @override
  String get openFullAiAnalysis => 'Full Analysis with AI';

  @override
  String get searchBrawlersHint => 'Search brawlers (EN or FA)...';

  @override
  String get filterAll => 'All';

  @override
  String get filterPower11 => 'Power 11';

  @override
  String get filterHypercharged => 'Hypercharged';

  @override
  String get filterUpgradePriority => 'Upgrade Priority';

  @override
  String get filterHighestTrophies => 'Highest Trophies';

  @override
  String get filterEasyPush => 'Easy Push';

  @override
  String get starPowersLabel => 'Star Powers';

  @override
  String get gadgetsLabel => 'Gadgets';

  @override
  String get gearsLabel => 'Gears';

  @override
  String get hyperchargeLabel => 'Hypercharge';

  @override
  String get ownedLabel => 'Owned';

  @override
  String get missingLabel => 'Locked';

  @override
  String get rustUpgradeScore => 'Rust Upgrade Priority Score';

  @override
  String get costToPower11 => 'Cost to Power 11';

  @override
  String get pushPotential => 'Push Potential';

  @override
  String get askAiAboutBrawler => 'Ask StarrIQ about this brawler';

  @override
  String get activeSeasonBadge => 'Active Season';

  @override
  String get seasonEndsIn => 'Time remaining until season end & auto-collect';

  @override
  String get seasonRewardsTitle => 'Key Season Rewards';

  @override
  String get newAndUpcomingTitle => 'Newest & Upcoming Brawlers';

  @override
  String get activeMapsMetaTitle => 'Live Maps & Meta Rotation';

  @override
  String get brawlerNewBadge => 'NEW';

  @override
  String get brawlerUpcomingBadge => 'UPCOMING';

  @override
  String get brawlerOwnedP11 => 'Owned at Power 11';

  @override
  String get aiCoachTitle => 'StarrIQ AI';

  @override
  String aiConnectedStatus(String tag, String trophies, String gems) {
    return 'Connected to $tag • $trophies Trophies • $gems Gems';
  }

  @override
  String get aiWelcomeMessage =>
      'Hey! I\'m StarrIQ AI, synced with your full account snapshot, Rust analytics, and resource vault. Ask me for strategic audits, upgrade plans, or attach a shop/lobby screenshot for instant analysis.';

  @override
  String get aiPromptAudit => 'Heavy Account Audit';

  @override
  String get aiPromptGems => 'Gem Strategy';

  @override
  String get aiPromptPower11 => 'Next Power 11';

  @override
  String get aiPromptSeason => 'Next Season Plan';

  @override
  String get aiInputHint => 'Ask StarrIQ Coach anything...';

  @override
  String get aiToolExecuting => 'Checking live data...';

  @override
  String get aiOfflineNotice =>
      'Could not reach Worker. Verify your Worker URL and Gemini API secret.';

  @override
  String get settingsTitle => 'Settings & About';

  @override
  String get preferencesGroup => 'Preferences';

  @override
  String get languageLabel => 'App Language';

  @override
  String get persianLabel => 'فارسی (RTL)';

  @override
  String get englishLabel => 'English (LTR)';

  @override
  String get hapticsAndRefreshLabel => 'Precision Haptics & 120Hz Lock';

  @override
  String get hapticsAndRefreshSub =>
      'Enable Kotlin native vibration engine and highest display refresh rate';

  @override
  String get playerTagManagerLabel => 'Player Tag Manager';

  @override
  String get switchTagAction => 'Switch Tag';

  @override
  String get clearCacheAction => 'Clear Image & API Cache';

  @override
  String get cacheClearedToast => 'Cache cleared successfully.';

  @override
  String get aboutDeveloperTitle => 'Lead Developer & Architect';

  @override
  String get developerName => 'Hossein Hamidi';

  @override
  String get developerRole => 'Lead Developer & Architect';

  @override
  String get developerBio =>
      '16-year-old Android developer and AI enthusiast from Iran building next-generation utilities and intelligent mobile apps.';

  @override
  String get techStackTitle => '4-Language StarrIQ Stack';

  @override
  String get viewGithubButton => 'GitHub Profile';

  @override
  String get refreshAction => 'Refresh';

  @override
  String get closeAction => 'Close';

  @override
  String get daysShort => 'D';

  @override
  String get hoursShort => 'H';

  @override
  String get minutesShort => 'M';

  @override
  String get secondsShort => 'S';

  @override
  String get demoDataBadge => 'Demo Mode';

  @override
  String get liveApiBadge => 'Live API';

  @override
  String get visionAnalyzing =>
      'Analyzing screenshot with Gemini 3.1 Flash-Lite...';

  @override
  String get pyIntelTitle => 'Python Deep Intelligence';

  @override
  String get pySourceLive => 'Python ML Live';

  @override
  String get pySourceKv => 'Python KV Meta';

  @override
  String get pySourceFallback => 'Edge Fallback';

  @override
  String get pyRecentWr => 'Recent WR';

  @override
  String get pyStreakLabel => 'Streak';

  @override
  String get pyTiltLockedIn => 'LOCKED IN';

  @override
  String get pyTiltStable => 'STABLE';

  @override
  String get pyTiltWarning => 'TILT WARNING';

  @override
  String get pyTiltHigh => 'HIGH TILT';

  @override
  String get pyNemesisAlert => 'Top Nemesis';

  @override
  String get pyCounterPick => 'P11 Counter';

  @override
  String pyPushForecastLabel(String matches, String target, String hours) {
    return '~$matches games to $target trophies (~${hours}h)';
  }

  @override
  String get pySheetTitle => 'Python ML Deep Intelligence Report';

  @override
  String get pyModeMasteryTitle => 'Mode Mastery (Wilson 95% CI)';

  @override
  String get pyTopNemesisTitle => 'Top 5 Nemesis Brawlers';

  @override
  String get pyHighVelocityTitle => 'Top 6 High-Velocity Push Brawlers';

  @override
  String get pyEconomyRoiTitle => 'Economy ROI Optimizer';

  @override
  String get aiPromptBattleLog => 'Analyze my Battle Log & Tilt';

  @override
  String get aiPromptPushForecast => 'Monte Carlo Push Forecast';

  @override
  String get techStackTitle5 => '5-Language StarrIQ Architecture';

  @override
  String get pythonStackTitle => 'Python (3.13+)';

  @override
  String get pythonStackDesc =>
      'Heavy ML Meta Engine, Battle Log Psychology & Monte Carlo Push Simulator';
}
