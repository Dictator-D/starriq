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
  String get onboardingHeadline => 'Brawl Stars Companion & Smart Coach';

  @override
  String get onboardingSubtitle =>
      'Enter your Player Tag to unlock live stats, real battle history, upgrade priorities, and smart coaching.';

  @override
  String get playerTagLabel => 'Player Tag';

  @override
  String get playerTagPlaceholder => 'e.g. QVCY99CCJ';

  @override
  String get playerTagInvalid =>
      'Invalid tag (allowed characters: 0289PYLQGRJCUV)';

  @override
  String get playerTagHintO =>
      'Letter O is automatically normalized to digit 0.';

  @override
  String get connectAccount => 'Connect Live Account';

  @override
  String get previewDemoMode => 'Open Preview Mode';

  @override
  String get syncStepProfile => 'Fetching live profile';

  @override
  String get syncStepRust => 'Syncing matches & brawlers';

  @override
  String get syncStepAi => 'Preparing smart coach';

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
  String get battleCardTitle => 'Player Profile';

  @override
  String get battleCardEditHint => 'Live stats from official game API';

  @override
  String get trophyRoad => 'Trophy Road';

  @override
  String get highestTrophies => 'Highest';

  @override
  String trophiesToNextReward(String count) {
    return '$count trophies to next milestone';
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
  String get prestigeTitle => 'Victories';

  @override
  String get powerIndexLabel => 'Account Score';

  @override
  String get wins3v3 => '3v3 Wins';

  @override
  String get winsSolo => 'Solo';

  @override
  String get winsDuo => 'Duo';

  @override
  String get vaultTitle => 'Resources';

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
  String get syncVaultTitle => 'Sync';

  @override
  String get syncVaultDesc =>
      'Live statistics are synced directly from the official game API.';

  @override
  String get scanScreenshot => 'Scan Screenshot';

  @override
  String get saveResources => 'Save';

  @override
  String get rustAiInsightTitle => 'Next Upgrade Priority';

  @override
  String get easyPushLabel => 'Easiest Trophy Push';

  @override
  String get topUpgradeLabel => 'Top Max Candidate';

  @override
  String get openFullAiAnalysis => 'Analyze with Smart Coach';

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
  String get rustUpgradeScore => 'Upgrade Priority Score';

  @override
  String get costToPower11 => 'Cost to Power 11';

  @override
  String get pushPotential => 'Push Potential';

  @override
  String get askAiAboutBrawler => 'Analyze this brawler with AI';

  @override
  String get activeSeasonBadge => 'Active Season';

  @override
  String get seasonEndsIn => 'Time remaining until season end';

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
  String get aiCoachTitle => 'Brawl Stars Smart Coach';

  @override
  String aiConnectedStatus(String tag, String trophies) {
    return '$tag • $trophies Trophies';
  }

  @override
  String get aiWelcomeMessage =>
      'Hey! Your live account stats and real match history are synced. Tap a quick action below or ask about your battle log, active maps, builds, or next Power 11 upgrade.';

  @override
  String get aiPromptAudit => 'Compare my top 2 brawlers';

  @override
  String get aiPromptGems => 'Check my trophy pace';

  @override
  String get aiPromptPower11 => 'Which brawler should I max next?';

  @override
  String get aiPromptSeason => 'Best team for active maps';

  @override
  String get aiPromptBattleLog => 'Analyze my real battle log';

  @override
  String get aiPromptPushForecast => 'Best brawlers for easy push';

  @override
  String get aiInputHint => 'Ask your coach anything...';

  @override
  String get aiToolExecuting => 'Checking live data...';

  @override
  String get aiOfflineNotice =>
      'Could not reach server. Please check your connection.';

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
  String get hapticsAndRefreshLabel => 'Precision Haptics & 120Hz';

  @override
  String get hapticsAndRefreshSub =>
      'Smoother touch feedback and high refresh rate support';

  @override
  String get playerTagManagerLabel => 'Player Tag Manager';

  @override
  String get switchTagAction => 'Switch Tag';

  @override
  String get clearCacheAction => 'Clear Local Cache';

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
  String get techStackTitle => 'Built With';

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
  String get demoDataBadge => 'Preview';

  @override
  String get liveApiBadge => 'Live';

  @override
  String get visionAnalyzing => 'Analyzing image...';

  @override
  String get pyIntelTitle => 'Recent Performance';

  @override
  String get pySourceLive => 'Live Data';

  @override
  String get pySourceKv => 'Stored History';

  @override
  String get pySourceFallback => 'Live Stats';

  @override
  String get pyRecentWr => 'Recent WR';

  @override
  String get pyStreakLabel => 'Streak';

  @override
  String get pyTiltLockedIn => 'Locked In';

  @override
  String get pyTiltStable => 'Stable';

  @override
  String get pyTiltWarning => 'Tilt Warning';

  @override
  String get pyTiltHigh => 'High Tilt';

  @override
  String get pyNemesisAlert => 'Toughest Opponent';

  @override
  String get pyCounterPick => 'P11 Counter';

  @override
  String pyPushForecastLabel(String matches, String target, String hours) {
    return '~$matches matches to $target (${hours}h)';
  }

  @override
  String get pySheetTitle => 'Recent Match Performance';

  @override
  String get pyModeMasteryTitle => 'Mode Breakdown';

  @override
  String get pyTopNemesisTitle => 'Toughest Enemy Brawlers';

  @override
  String get pyHighVelocityTitle => 'Fastest Trophy Push Picks';

  @override
  String get pyEconomyRoiTitle => 'Key Highlights';

  @override
  String get techStackTitle5 => 'Architecture Stack';

  @override
  String get pythonStackTitle => 'Analytics';

  @override
  String get pythonStackDesc =>
      'Real battle log insights and tactical draft scoring';
}
