// Canonical December 2026 game data formulas:
// - 8-Tier / 24-Level Fame Table (Global -> Starr Force III = 449,100)
// - Accurate Trophy Road milestones (0 -> 105,000+) with previous/next reward preview
// - Path to Prestige Tier 1 / 2 / 3+ (4+ shares Tier 3 Gold icon)
// - Brawler Blast credit costs (replaced Starr Road in Sept 2026)
// - Exact P1->P11 upgrade cost matrix (7,765 Coins + 3,740 PP) + Abilities + Buffies
// - Exact 2026 Shop Gem ROI evaluator

import '../../core/assets/asset_registry.dart';
import '../models/starriq_models.dart';

class TrophyRoadMilestone {
  const TrophyRoadMilestone({
    required this.trophies,
    required this.rewardType,
    required this.rewardLabelFa,
    required this.rewardLabelEn,
    required this.amountLabel,
    required this.iconUrl,
    this.isMajor = false,
  });

  final int trophies;
  final String rewardType; // starr_drop | legendary_drop | credits | coins | pp | hc_drop | chaos_drop
  final String rewardLabelFa;
  final String rewardLabelEn;
  final String amountLabel;
  final String iconUrl;
  final bool isMajor;
}

class FameLevelDef {
  const FameLevelDef({
    required this.levelIndex,
    required this.tierName,
    required this.subLevel,
    required this.labelEn,
    required this.labelFa,
    required this.minPoints,
    required this.nextPoints,
    required this.rewardEn,
    required this.rewardFa,
    required this.accentHex,
    required this.iconIndex,
    this.isNewest = false,
  });

  final int levelIndex; // 0..23
  final String tierName;
  final int subLevel; // 1..3
  final String labelEn;
  final String labelFa;
  final int minPoints;
  final int nextPoints;
  final String rewardEn;
  final String rewardFa;
  final String accentHex;
  final int iconIndex; // Legacy fallback index
  final bool isNewest;

  String get iconUrl => AssetRegistry.fameAsset(tierName);
}

class FameTierInfo {
  const FameTierInfo({
    required this.levelIndex,
    required this.tierName,
    required this.labelFa,
    required this.minPoints,
    required this.nextTierName,
    required this.nextTierNameFa,
    required this.nextPoints,
    required this.remainingPoints,
    required this.progress,
    required this.emblemUrl,
    required this.accentHex,
  });

  final int levelIndex;
  final String tierName;
  final String labelFa;
  final int minPoints;
  final String nextTierName;
  final String nextTierNameFa;
  final int nextPoints;
  final int remainingPoints;
  final double progress; // 0..1
  final String emblemUrl;
  final String accentHex;
}

class UpgradeCostResult {
  const UpgradeCostResult({
    required this.coins,
    required this.powerPoints,
    required this.gemEquivalent,
    required this.breakdown,
  });

  final int coins;
  final int powerPoints;
  final double gemEquivalent;
  final List<String> breakdown;
}

class ShopOfferVerdict {
  const ShopOfferVerdict({
    required this.totalGemValue,
    required this.effectivePriceGems,
    required this.valueMultiplier,
    required this.verdictCode,
    required this.verdictFa,
    required this.verdictEn,
    required this.itemsSummary,
  });

  final double totalGemValue;
  final double effectivePriceGems;
  final double valueMultiplier;
  final String verdictCode; // GREAT_VALUE | FAIR_VALUE | TRAP_SKIP
  final String verdictFa;
  final String verdictEn;
  final List<String> itemsSummary;
}

class BalanceShiftEntry {
  const BalanceShiftEntry({
    required this.brawlerName,
    required this.brawlerId,
    required this.impactPct, // positive = buff, negative = nerf
    required this.noteFa,
    required this.noteEn,
  });

  final String brawlerName;
  final int brawlerId;
  final double impactPct;
  final String noteFa;
  final String noteEn;
}

class ProgressionData {
  ProgressionData._();

  static const Map<String, int> brawlerBlastCredits = {
    'rare': 160,
    'super rare': 430,
    'epic': 925,
    'mythic': 1900,
    'legendary': 3800,
    'ultra': 5500,
    'ultra legendary': 5500,
  };

  static int creditsForRarity(String rarity) {
    return brawlerBlastCredits[rarity.toLowerCase().trim()] ?? 1900;
  }

  /// Exact 8-Tier / 24-Level Fame table (December 2026: Starr Force III = 449,100).
  static final List<FameLevelDef> fameLevels2026 = _buildFameLevels();

  static List<FameLevelDef> _buildFameLevels() {
    const tiers = <({
      String en,
      String fa,
      List<int> th,
      String color,
      int iconIdx,
      bool newest,
    })>[
      (en: 'Global Fame', fa: 'فیم گلوبال', th: [0, 2000, 4000, 6000], color: '#60A5FA', iconIdx: 1, newest: false),
      (en: 'Lunar Fame', fa: 'فیم لونار', th: [6000, 9200, 12400, 15600], color: '#818CF8', iconIdx: 2, newest: false),
      (en: 'Martian Fame', fa: 'فیم مارشین', th: [15600, 20400, 25200, 30000], color: '#FB7185', iconIdx: 4, newest: false),
      (en: 'Saturnian Fame', fa: 'فیم ساتورنین', th: [30000, 35000, 45100, 52000], color: '#F59E0B', iconIdx: 6, newest: false),
      (en: 'Solar Fame', fa: 'فیم سولار', th: [52000, 64000, 76000, 89100], color: '#EAB949', iconIdx: 11, newest: false),
      (en: 'Meteoric Fame', fa: 'فیم متئوریک', th: [89100, 109100, 129100, 149100], color: '#F97316', iconIdx: 9, newest: false),
      (en: 'Alien Fame', fa: 'فیم الین', th: [149100, 199100, 249100, 299100], color: '#10B981', iconIdx: 10, newest: false),
      (en: 'Starr Force Fame', fa: 'فیم استار فورس', th: [299100, 374100, 449100, 524100], color: '#A855F7', iconIdx: 12, newest: true),
    ];

    const roman = ['I', 'II', 'III'];
    final out = <FameLevelDef>[];
    for (var tIdx = 0; tIdx < tiers.length; tIdx++) {
      final tier = tiers[tIdx];
      for (var sIdx = 0; sIdx < 3; sIdx++) {
        out.add(
          FameLevelDef(
            levelIndex: tIdx * 3 + sIdx,
            tierName: tier.en,
            subLevel: sIdx + 1,
            labelEn: '${tier.en} ${roman[sIdx]}',
            labelFa: '${tier.fa} ${roman[sIdx]}',
            minPoints: tier.th[sIdx],
            nextPoints: tier.th[sIdx + 1],
            rewardEn: sIdx == 0
                ? 'Battle Card Background'
                : sIdx == 1
                    ? 'Player Icon'
                    : 'Exclusive Pin',
            rewardFa: sIdx == 0
                ? 'پس‌زمینه بتل‌کارت'
                : sIdx == 1
                    ? 'آیکون پروفایل'
                    : 'پین اختصاصی',
            accentHex: tier.color,
            iconIndex: tier.iconIdx,
            isNewest: tier.newest,
          ),
        );
      }
    }
    return out;
  }

  /// Resolves Fame tier progress strictly from live Fame points & tier label.
  static FameTierInfo resolveFameProgress(String tierName, int points) {
    final clean = tierName.trim().toLowerCase();
    FameLevelDef? matched;
    if (clean.isNotEmpty) {
      for (final lvl in fameLevels2026) {
        if (lvl.labelEn.toLowerCase() == clean) {
          matched = lvl;
          break;
        }
      }
    }
    matched ??= fameLevels2026.lastWhere(
      (l) => points >= l.minPoints,
      orElse: () => fameLevels2026.first,
    );

    final idx = matched.levelIndex;
    final nextLvl = idx < fameLevels2026.length - 1 ? fameLevels2026[idx + 1] : matched;
    final span = (matched.nextPoints - matched.minPoints).clamp(1, 200000);
    final prog = ((points - matched.minPoints) / span).clamp(0.0, 1.0);
    final rem = (matched.nextPoints - points).clamp(0, 200000);

    return FameTierInfo(
      levelIndex: idx,
      tierName: tierName.isNotEmpty ? tierName : matched.labelEn,
      labelFa: matched.labelFa,
      minPoints: matched.minPoints,
      nextTierName: nextLvl.labelEn,
      nextTierNameFa: nextLvl.labelFa,
      nextPoints: matched.nextPoints,
      remainingPoints: rem,
      progress: prog,
      emblemUrl: matched.iconUrl,
      accentHex: matched.accentHex,
    );
  }

  /// Generates accurate Trophy Road milestones (0 -> 105,000+ trophies).
  static List<TrophyRoadMilestone> buildTrophyRoadMilestones() {
    final list = <TrophyRoadMilestone>[];
    for (var t = 100; t <= 1000; t += 100) {
      list.add(_milestoneAt(t));
    }
    for (var t = 1200; t <= 5000; t += 200) {
      list.add(_milestoneAt(t));
    }
    for (var t = 5500; t <= 50000; t += 500) {
      list.add(_milestoneAt(t));
    }
    for (var t = 51000; t <= 105000; t += 1000) {
      list.add(_milestoneAt(t));
    }
    return list;
  }

  static TrophyRoadMilestone _milestoneAt(int t) {
    if (t % 10000 == 0) {
      return TrophyRoadMilestone(
        trophies: t,
        rewardType: 'hc_drop',
        rewardLabelFa: 'هایپرشارژ دراپ',
        rewardLabelEn: 'Hypercharge Drop',
        amountLabel: 'x1',
        iconUrl: AssetRegistry.boxIcon(5),
        isMajor: true,
      );
    }
    if (t % 5000 == 0) {
      return TrophyRoadMilestone(
        trophies: t,
        rewardType: 'legendary_drop',
        rewardLabelFa: 'استار دراپ افسانه‌ای',
        rewardLabelEn: 'Legendary Starr Drop',
        amountLabel: 'x1',
        iconUrl: AssetRegistry.boxIcon(5),
        isMajor: true,
      );
    }
    if (t % 2000 == 0) {
      return TrophyRoadMilestone(
        trophies: t,
        rewardType: 'credits',
        rewardLabelFa: 'کردیت تروفی رود',
        rewardLabelEn: 'Trophy Road Credits',
        amountLabel: t >= 50000 ? '250' : '150',
        iconUrl: AssetRegistry.recordBadge(11),
        isMajor: true,
      );
    }
    if (t % 1000 == 0) {
      return TrophyRoadMilestone(
        trophies: t,
        rewardType: 'starr_drop',
        rewardLabelFa: 'استار دراپ میتیک',
        rewardLabelEn: 'Mythic Starr Drop',
        amountLabel: 'x1',
        iconUrl: AssetRegistry.boxIcon(4),
        isMajor: true,
      );
    }
    if (t % 500 == 0) {
      final isCoins = (t ~/ 500).isOdd;
      return TrophyRoadMilestone(
        trophies: t,
        rewardType: isCoins ? 'coins' : 'pp',
        rewardLabelFa: isCoins ? 'سکه تروفی رود' : 'پاور پوینت',
        rewardLabelEn: isCoins ? 'Coins' : 'Power Points',
        amountLabel: isCoins ? '300' : '150',
        iconUrl: AssetRegistry.boxIcon(isCoins ? 1 : 2),
      );
    }
    return TrophyRoadMilestone(
      trophies: t,
      rewardType: 'starr_drop',
      rewardLabelFa: 'استار دراپ',
      rewardLabelEn: 'Starr Drop',
      amountLabel: 'x1',
      iconUrl: AssetRegistry.boxIcon(2),
    );
  }

  static ({
    TrophyRoadMilestone previous,
    TrophyRoadMilestone next,
    List<TrophyRoadMilestone> window,
    int remaining,
    double progress,
  }) getWindowForTrophies(int currentTrophies) {
    final all = buildTrophyRoadMilestones();
    var nextIdx = all.indexWhere((m) => m.trophies > currentTrophies);
    if (nextIdx == -1) nextIdx = all.length - 1;
    final prevIdx = nextIdx > 0 ? nextIdx - 1 : 0;
    final prev = all[prevIdx];
    final next = all[nextIdx];
    final span = (next.trophies - prev.trophies).clamp(1, 100000);
    final prog = ((currentTrophies - prev.trophies) / span).clamp(0.0, 1.0);
    final remaining = (next.trophies - currentTrophies).clamp(0, 200000);
    final start = (prevIdx - 6).clamp(0, all.length - 1);
    final end = (nextIdx + 12).clamp(start + 1, all.length);
    return (
      previous: prev,
      next: next,
      window: all.sublist(start, end),
      remaining: remaining,
      progress: prog,
    );
  }

  /// Path to Prestige 2026 badge rule:
  /// Tier 1 (1,000-1,999) -> 1 (Silver-Sapphire)
  /// Tier 2 (2,000-2,999) -> 2 (Imperial Crimson)
  /// Tier 3+ (3,000+, including 4+) -> 3 (Radiant Gold — MUST share Tier 3!)
  static int prestigeBadgeTier(int prestigeLevel, int trophies) {
    final level = prestigeLevel > (trophies ~/ 1000) ? prestigeLevel : (trophies ~/ 1000);
    if (level >= 3) return 3;
    if (level == 2) return 2;
    if (level == 1) return 1;
    return 0;
  }

  static PrestigeSummaryModel computePrestigeSummary(PlayerProfileModel player) {
    var t1 = 0;
    var t2 = 0;
    var t3Plus = 0;
    var summed = 0;
    for (final b in player.brawlers) {
      final lvl = b.prestigeLevel > (b.trophies ~/ 1000) ? b.prestigeLevel : (b.trophies ~/ 1000);
      summed += lvl;
      if (lvl >= 3) {
        t3Plus++;
      } else if (lvl == 2) {
        t2++;
      } else if (lvl == 1) {
        t1++;
      }
    }
    return PrestigeSummaryModel(
      totalPrestigeCount: player.prestigeCount > 0 ? player.prestigeCount : summed,
      tier1Count: t1,
      tier2Count: t2,
      tier3PlusCount: t3Plus,
    );
  }

  // Exact 2026 Brawler Upgrade Cost Matrix (P1->P11 = 7,765 Coins + 3,740 PP)
  static const Map<int, int> _stepCoins = {
    1: 20,
    2: 35,
    3: 75,
    4: 140,
    5: 290,
    6: 480,
    7: 800,
    8: 1250,
    9: 1875,
    10: 2800,
  };

  static const Map<int, int> _stepPp = {
    1: 20,
    2: 30,
    3: 50,
    4: 80,
    5: 130,
    6: 210,
    7: 340,
    8: 550,
    9: 890,
    10: 1440,
  };

  static UpgradeCostResult calculateUpgradeCost({
    required int fromPower,
    required int toPower,
    int gadgets = 0,
    int starPowers = 0,
    int gears = 0,
    int epicGears = 0,
    int mythicGears = 0,
    bool hypercharge = false,
    int buffies = 0,
  }) {
    final start = fromPower.clamp(1, 11);
    final end = toPower.clamp(start, 11);
    var coins = 0;
    var pp = 0;
    final breakdown = <String>[];

    for (var p = start; p < end; p++) {
      coins += _stepCoins[p] ?? 0;
      pp += _stepPp[p] ?? 0;
    }
    if (end > start) breakdown.add('P$start -> P$end: ${coins}C + ${pp}PP');
    if (gadgets > 0) {
      coins += gadgets * 1000;
      breakdown.add('Gadget x$gadgets: ${gadgets * 1000}C');
    }
    if (starPowers > 0) {
      coins += starPowers * 2000;
      breakdown.add('Star Power x$starPowers: ${starPowers * 2000}C');
    }
    if (gears > 0) {
      coins += gears * 1000;
      breakdown.add('Gear x$gears: ${gears * 1000}C');
    }
    if (epicGears > 0) {
      coins += epicGears * 1500;
      breakdown.add('Epic Gear x$epicGears: ${epicGears * 1500}C');
    }
    if (mythicGears > 0) {
      coins += mythicGears * 2000;
      breakdown.add('Mythic Gear x$mythicGears: ${mythicGears * 2000}C');
    }
    if (hypercharge) {
      coins += 5000;
      breakdown.add('Hypercharge: 5000C');
    }
    final safeBuffies = buffies.clamp(0, 3);
    if (safeBuffies > 0) {
      coins += safeBuffies * 1000;
      pp += safeBuffies * 2000;
      breakdown.add('Buffie x$safeBuffies: ${safeBuffies * 1000}C + ${safeBuffies * 2000}PP');
    }

    return UpgradeCostResult(
      coins: coins,
      powerPoints: pp,
      gemEquivalent: double.parse((coins / 10 + pp / 10).toStringAsFixed(1)),
      breakdown: breakdown,
    );
  }

  /// Exact 2026 Shop Gem ROI Baseline evaluator.
  static ShopOfferVerdict evaluateShopOffer({
    required double priceGems,
    int coins = 0,
    int powerPoints = 0,
    int bling = 0,
    int credits = 0,
    int starrDrops = 0,
    int mythicDrops = 0,
    int legendaryDrops = 0,
    int chaosDrops = 0,
    int hypercharges = 0,
    int buffies = 0,
    int rareSkins = 0,
    int superRareSkins = 0,
    int epicSkins = 0,
    int mythicSkins = 0,
    int legendarySkins = 0,
    int hyperchargeSkins = 0,
  }) {
    var val = 0.0;
    final items = <String>[];

    void add(int qty, double unitGems, String label) {
      if (qty <= 0) return;
      final sub = qty * unitGems;
      val += sub;
      items.add('$label x$qty (~${sub.toStringAsFixed(1)}G)');
    }

    add(coins, 1 / 10.0, 'Coins');
    add(powerPoints, 1 / 10.0, 'PP');
    add(bling, 1 / 33.0, 'Bling');
    add(credits, 1 / 5.5, 'Credits');
    add(starrDrops, 12.0, 'Starr Drop');
    add(mythicDrops, 35.0, 'Mythic Drop');
    add(legendaryDrops, 75.0, 'Leg Drop');
    add(chaosDrops, 63.7, 'Chaos Drop');
    add(hypercharges, 500.0, 'Hypercharge');
    add(buffies, 300.0, 'Buffie');
    add(rareSkins, 29.0, 'Rare Skin');
    add(superRareSkins, 79.0, 'SR Skin');
    add(epicSkins, 149.0, 'Epic Skin');
    add(mythicSkins, 199.0, 'Mythic Skin');
    add(legendarySkins, 299.0, 'Leg Skin');
    add(hyperchargeSkins, 499.0, 'HC Skin');

    final safePrice = priceGems <= 0 ? 1.0 : priceGems;
    final mult = double.parse((val / safePrice).toStringAsFixed(2));
    final code = mult >= 2.5
        ? 'GREAT_VALUE'
        : mult >= 1.3
            ? 'FAIR_VALUE'
            : 'TRAP_SKIP';

    return ShopOfferVerdict(
      totalGemValue: double.parse(val.toStringAsFixed(1)),
      effectivePriceGems: safePrice,
      valueMultiplier: mult,
      verdictCode: code,
      verdictFa: code == 'GREAT_VALUE'
          ? 'ارزش خرید عالی'
          : code == 'FAIR_VALUE'
              ? 'ارزش منطقی / معمولی'
              : 'تله / نگیر!',
      verdictEn: code == 'GREAT_VALUE'
          ? 'High Value Buy'
          : code == 'FAIR_VALUE'
              ? 'Fair / Average Value'
              : 'Trap — Skip!',
      itemsSummary: items,
    );
  }

  /// Official 2026 Records level point thresholds (matching `csv_logic/record_levels`).
  static const List<({int level, int points})> recordLevels2026 = [
    (level: 0, points: 0),
    (level: 1, points: 50),
    (level: 2, points: 300),
    (level: 3, points: 1000),
    (level: 4, points: 2000),
    (level: 5, points: 7000),
    (level: 6, points: 20000),
    (level: 7, points: 45000),
    (level: 8, points: 70000),
    (level: 9, points: 95000),
    (level: 10, points: 120000),
    (level: 11, points: 145000),
    (level: 12, points: 165000),
  ];

  static ({int level, int nextLevelPoints, double progress}) resolveRecordProgress(int points) {
    var current = recordLevels2026.first;
    var next = recordLevels2026[1];
    for (var i = 0; i < recordLevels2026.length; i++) {
      if (points >= recordLevels2026[i].points) {
        current = recordLevels2026[i];
        next = i < recordLevels2026.length - 1 ? recordLevels2026[i + 1] : current;
      }
    }
    final span = (next.points - current.points).clamp(1, 200000);
    final prog = next.level == current.level
        ? 1.0
        : ((points - current.points) / span).clamp(0.0, 1.0);
    return (level: current.level, nextLevelPoints: next.points, progress: prog);
  }

  /// Rebalanced Level 11 upgrade optimizer (v1.4.0):
  /// Heavily favors proximity (Level 9/10), personal trophy & battlelog usage,
  /// Ranked role coverage deficits, and Hypercharge ownership over raw meta bias.
  static ({BrawlerModel brawler, UpgradeCostResult cost, double roiScore, String reasonFa, String reasonEn})?
      pickBestRoiUpgrade(
    PlayerProfileModel player,
    ResourcesModel resources, {
    List<BattleLogEntryModel> recentBattles = const [],
  }) {
    final candidates = player.brawlers.where((b) => b.power < 11).toList();
    if (candidates.isEmpty) return null;

    final l11ByClass = <String, int>{};
    for (final b in player.brawlers.where((x) => x.power >= 11)) {
      final k = b.className.toLowerCase();
      l11ByClass[k] = (l11ByClass[k] ?? 0) + 1;
    }

    final playsByBrawler = <int, int>{};
    for (final m in recentBattles) {
      if (m.userBrawlerId > 0) {
        playsByBrawler[m.userBrawlerId] = (playsByBrawler[m.userBrawlerId] ?? 0) + 1;
      }
    }

    BrawlerModel? best;
    UpgradeCostResult? bestCost;
    var bestScore = -1.0;
    var bestReasonFa = '';
    var bestReasonEn = '';

    for (final b in candidates) {
      final cost = calculateUpgradeCost(
        fromPower: b.power,
        toPower: 11,
        hypercharge: !b.hasHypercharge,
      );
      final proximityBonus = switch (b.power) {
        10 => 38.0,
        9 => 28.0,
        8 => 16.0,
        7 => 7.0,
        _ => 3.0,
      };
      final trophyProx = ((b.trophies / 1000.0) * 0.65 + (b.highestTrophies / 1000.0) * 0.35)
              .clamp(0.0, 1.15) *
          22.0;
      final recentPlays = playsByBrawler[b.id] ?? 0;
      final playHistoryBonus = (recentPlays * 2.5).clamp(0.0, 10.0);
      final roleCount = l11ByClass[b.className.toLowerCase()] ?? 0;
      final coverageBonus = roleCount == 0
          ? 10.0
          : roleCount == 1
              ? 7.0
              : roleCount == 2
                  ? 4.0
                  : 1.0;
      final metaBonus = (b.metaWinRate - 46.0).clamp(-3.0, 10.0) * 1.4;
      final hcBonus = b.hasHypercharge ? (b.power >= 9 ? 11.0 : 5.0) : 0.0;
      final affordabilityBonus =
          resources.hasValues && resources.coins >= cost.coins && resources.powerPoints >= cost.powerPoints
              ? 12.0
              : 0.0;

      final score = proximityBonus +
          trophyProx +
          playHistoryBonus +
          coverageBonus +
          metaBonus +
          hcBonus +
          affordabilityBonus;

      if (score > bestScore) {
        bestScore = score;
        best = b;
        bestCost = cost;
        if (b.power == 10 && b.hasHypercharge) {
          bestReasonFa = 'فقط یک قدم تا لول ۱۱ با هایپرشارژ آماده';
          bestReasonEn = 'One step to Level 11 with Hypercharge ready';
        } else if (b.power == 10) {
          bestReasonFa = 'کم‌ترین هزینه تا لول ۱۱ و آماده برای رنکد';
          bestReasonEn = 'Lowest cost to finish Level 11 for Ranked';
        } else if (roleCount <= 1 && b.power >= 9) {
          bestReasonFa = 'پُر کردن کمبود کلاس ${b.className} در رنکد';
          bestReasonEn = 'Fills Ranked ${b.className} roster gap';
        } else if (recentPlays >= 2) {
          bestReasonFa = 'پرکاربرد در بتل‌لاگ اخیر و نزدیک به مکس';
          bestReasonEn = 'High recent battlelog usage & close to max';
        } else {
          bestReasonFa = 'تعادل خوب بین کاپ فعلی، سطح و متای سیزن';
          bestReasonEn = 'Balanced proximity, trophies & season meta';
        }
      }
    }

    if (best == null || bestCost == null) return null;
    return (
      brawler: best,
      cost: bestCost,
      roiScore: bestScore,
      reasonFa: bestReasonFa,
      reasonEn: bestReasonEn,
    );
  }

  /// December 2026 Season Balance Shifts for the diverging Buffs vs Nerfs chart.
  static const List<BalanceShiftEntry> seasonBalanceShifts = [
    BalanceShiftEntry(brawlerName: 'Hank', brawlerId: 16000069, impactPct: 16, noteFa: 'باف بقا و فشار در Hot Zone', noteEn: 'HP & pressure buff in Hot Zone'),
    BalanceShiftEntry(brawlerName: 'Mandy', brawlerId: 16000065, impactPct: 13, noteFa: 'سرعت شارژ و برد بهتر در مپ باز', noteEn: 'Stronger lane control on open maps'),
    BalanceShiftEntry(brawlerName: 'Draco', brawlerId: 16000080, impactPct: 11, noteFa: 'افزایش خروجی سوپر', noteEn: 'Higher Super uptime'),
    BalanceShiftEntry(brawlerName: 'Gus', brawlerId: 16000061, impactPct: 8, noteFa: 'شیلد و کنترل لاین مطمئن‌تر', noteEn: 'Safer shield & mid-lane hold'),
    BalanceShiftEntry(brawlerName: 'Angelo', brawlerId: 16000077, impactPct: -7, noteFa: 'نرف جزئی سرعت شارژ تیر', noteEn: 'Minor charge-speed nerf'),
    BalanceShiftEntry(brawlerName: 'Moe', brawlerId: 16000084, impactPct: -11, noteFa: 'کاهش دمیج پراکنده در فاصله نزدیک', noteEn: 'Reduced close burst damage'),
    BalanceShiftEntry(brawlerName: 'Kenji', brawlerId: 16000085, impactPct: -14, noteFa: 'کاهش سرعت ریکاوری و شارژ هایپر', noteEn: 'Lower sustain & Hyper charge rate'),
  ];
}
