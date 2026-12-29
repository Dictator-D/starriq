import 'dart:convert';
import 'dart:ffi' as ffi;
import 'dart:io' show Platform;
import 'dart:math' as math;
import 'package:ffi/ffi.dart';
import '../../data/models/starriq_models.dart';

class PowerIndexReport {
  const PowerIndexReport({
    required this.overallScore,
    required this.maxedDepth,
    required this.trophyEfficiency,
    required this.competitiveMastery,
    required this.collectionCompleteness,
    required this.power11Count,
    required this.hyperchargeCount,
    required this.grade,
  });

  final double overallScore;
  final double maxedDepth;
  final double trophyEfficiency;
  final double competitiveMastery;
  final double collectionCompleteness;
  final int power11Count;
  final int hyperchargeCount;
  final String grade;

  factory PowerIndexReport.fromJson(Map<String, dynamic> json) =>
      PowerIndexReport(
        overallScore: (json['overallScore'] as num?)?.toDouble() ?? 0,
        maxedDepth: (json['maxedDepth'] as num?)?.toDouble() ?? 0,
        trophyEfficiency: (json['trophyEfficiency'] as num?)?.toDouble() ?? 0,
        competitiveMastery:
            (json['competitiveMastery'] as num?)?.toDouble() ?? 0,
        collectionCompleteness:
            (json['collectionCompleteness'] as num?)?.toDouble() ?? 0,
        power11Count: (json['power11Count'] as num?)?.toInt() ?? 0,
        hyperchargeCount: (json['hyperchargeCount'] as num?)?.toInt() ?? 0,
        grade: (json['grade'] as String?) ?? 'B',
      );

  Map<String, dynamic> toJson() => {
        'overallScore': overallScore,
        'maxedDepth': maxedDepth,
        'trophyEfficiency': trophyEfficiency,
        'competitiveMastery': competitiveMastery,
        'collectionCompleteness': collectionCompleteness,
        'grade': grade,
      };
}

class UpgradeRecommendation {
  const UpgradeRecommendation({
    required this.id,
    required this.name,
    required this.currentPower,
    required this.trophies,
    required this.coinsNeeded,
    required this.ppNeeded,
    required this.metaWeight,
    required this.priorityScore,
    required this.affordableNow,
    required this.reasonCode,
  });

  final int id;
  final String name;
  final int currentPower;
  final int trophies;
  final int coinsNeeded;
  final int ppNeeded;
  final double metaWeight;
  final double priorityScore;
  final bool affordableNow;
  final String reasonCode;

  factory UpgradeRecommendation.fromJson(Map<String, dynamic> json) =>
      UpgradeRecommendation(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: (json['name'] as String?) ?? '',
        currentPower: (json['currentPower'] as num?)?.toInt() ?? 1,
        trophies: (json['trophies'] as num?)?.toInt() ?? 0,
        coinsNeeded: (json['coinsNeeded'] as num?)?.toInt() ?? 0,
        ppNeeded: (json['ppNeeded'] as num?)?.toInt() ?? 0,
        metaWeight: (json['metaWeight'] as num?)?.toDouble() ?? 50.0,
        priorityScore: (json['priorityScore'] as num?)?.toDouble() ?? 0,
        affordableNow: (json['affordableNow'] as bool?) ?? false,
        reasonCode: (json['reasonCode'] as String?) ?? 'ROSTER_DEPTH',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'power': currentPower,
        'trophies': trophies,
        'priorityScore': priorityScore,
        'coinsNeeded': coinsNeeded,
        'ppNeeded': ppNeeded,
        'reasonCode': reasonCode,
      };
}

class EasyPushCandidate {
  const EasyPushCandidate({
    required this.id,
    required this.name,
    required this.power,
    required this.trophies,
    required this.accountAverageTrophies,
    required this.gainPotential,
    required this.difficultyLabel,
  });

  final int id;
  final String name;
  final int power;
  final int trophies;
  final int accountAverageTrophies;
  final int gainPotential;
  final String difficultyLabel;

  factory EasyPushCandidate.fromJson(Map<String, dynamic> json) =>
      EasyPushCandidate(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: (json['name'] as String?) ?? '',
        power: (json['power'] as num?)?.toInt() ?? 9,
        trophies: (json['trophies'] as num?)?.toInt() ?? 0,
        accountAverageTrophies:
            (json['accountAverageTrophies'] as num?)?.toInt() ?? 0,
        gainPotential: (json['gainPotential'] as num?)?.toInt() ?? 0,
        difficultyLabel: (json['difficultyLabel'] as String?) ?? 'EASY',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'power': power,
        'trophies': trophies,
        'gainPotential': gainPotential,
      };
}

class LandmarkGoal {
  const LandmarkGoal({
    required this.targetTrophies,
    required this.remaining,
    required this.progressPercent,
    required this.rewardHint,
  });

  final int targetTrophies;
  final int remaining;
  final double progressPercent;
  final String rewardHint;

  factory LandmarkGoal.fromJson(Map<String, dynamic> json) => LandmarkGoal(
        targetTrophies: (json['targetTrophies'] as num?)?.toInt() ?? 0,
        remaining: (json['remaining'] as num?)?.toInt() ?? 0,
        progressPercent: (json['progressPercent'] as num?)?.toDouble() ?? 0,
        rewardHint: (json['rewardHint'] as String?) ?? '',
      );
}

class MilestoneProjection {
  const MilestoneProjection({
    required this.currentTrophies,
    required this.highestTrophies,
    required this.nextRewardTier,
    required this.majorLandmarks,
    required this.easyPushBrawlers,
  });

  final int currentTrophies;
  final int highestTrophies;
  final LandmarkGoal nextRewardTier;
  final List<LandmarkGoal> majorLandmarks;
  final List<EasyPushCandidate> easyPushBrawlers;

  factory MilestoneProjection.fromJson(Map<String, dynamic> json) =>
      MilestoneProjection(
        currentTrophies: (json['currentTrophies'] as num?)?.toInt() ?? 0,
        highestTrophies: (json['highestTrophies'] as num?)?.toInt() ?? 0,
        nextRewardTier: LandmarkGoal.fromJson(
          Map<String, dynamic>.from((json['nextRewardTier'] as Map?) ?? {}),
        ),
        majorLandmarks: ((json['majorLandmarks'] as List?) ?? const [])
            .map((e) =>
                LandmarkGoal.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        easyPushBrawlers: ((json['easyPushBrawlers'] as List?) ?? const [])
            .map((e) =>
                EasyPushCandidate.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

class FullAnalysisReport {
  const FullAnalysisReport({
    required this.powerIndex,
    required this.upgradePriorities,
    required this.milestones,
    required this.viaNativeRust,
  });

  final PowerIndexReport powerIndex;
  final List<UpgradeRecommendation> upgradePriorities;
  final MilestoneProjection milestones;
  final bool viaNativeRust;
}

typedef _AnalyzeNativeFn = ffi.Pointer<Utf8> Function(ffi.Pointer<Utf8>);
typedef _AnalyzeDartFn = ffi.Pointer<Utf8> Function(ffi.Pointer<Utf8>);
typedef _FreeNativeFn = ffi.Void Function(ffi.Pointer<Utf8>);
typedef _FreeDartFn = void Function(ffi.Pointer<Utf8>);

/// Bridge to the compiled Rust `libstarriq_core.so` crate via `dart:ffi`.
/// If the shared library is not bundled for the current ABI/test host, executes
/// a mathematically identical pure-Dart mirror of `engine/src/*.rs`.
class StarrIqEngineBridge {
  StarrIqEngineBridge._() {
    _tryBindNative();
  }

  static final StarrIqEngineBridge instance = StarrIqEngineBridge._();

  _AnalyzeDartFn? _analyzeFn;
  _FreeDartFn? _freeFn;

  bool get isNativeLoaded => _analyzeFn != null && _freeFn != null;

  void _tryBindNative() {
    try {
      if (!Platform.isAndroid && !Platform.isLinux) return;
      final lib = ffi.DynamicLibrary.open('libstarriq_core.so');
      _analyzeFn = lib
          .lookup<ffi.NativeFunction<_AnalyzeNativeFn>>(
            'starriq_analyze_account',
          )
          .asFunction();
      _freeFn = lib
          .lookup<ffi.NativeFunction<_FreeNativeFn>>('starriq_free_string')
          .asFunction();
    } catch (_) {
      _analyzeFn = null;
      _freeFn = null;
    }
  }

  FullAnalysisReport analyze(
    PlayerProfileModel player,
    ResourcesModel resources,
  ) {
    final payload = {
      'player': {
        'tag': player.tag,
        'name': player.name,
        'trophies': player.trophies,
        'highestTrophies': player.highestTrophies,
        'threeVsThreeVictories': player.threeVsThreeVictories,
        'soloVictories': player.soloVictories,
        'duoVictories': player.duoVictories,
        'rankedElo': player.rankedCurrentElo,
        'totalBrawlersInGame': player.totalBrawlersInGame,
        'brawlers': player.brawlers
            .map((b) => {
                  'id': b.id,
                  'name': b.name,
                  'power': b.power,
                  'rank': b.rank,
                  'trophies': b.trophies,
                  'highestTrophies': b.highestTrophies,
                  'hasHypercharge': b.hasHypercharge,
                  'starPowersOwned': b.ownedStarPowersCount,
                  'gadgetsOwned': b.ownedGadgetsCount,
                  'gearsOwned': b.gears.length,
                  'metaWinRate': b.metaWinRate,
                })
            .toList(),
      },
      'metaScores': <String, double>{},
      'budgetCoins': resources.coins,
      'budgetPp': resources.powerPoints,
    };

    if (isNativeLoaded) {
      final inputPtr = jsonEncode(payload).toNativeUtf8();
      try {
        final outPtr = _analyzeFn!(inputPtr);
        if (outPtr != ffi.nullptr) {
          final jsonStr = outPtr.toDartString();
          _freeFn!(outPtr);
          final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
          if (!decoded.containsKey('error')) {
            return FullAnalysisReport(
              powerIndex: PowerIndexReport.fromJson(
                Map<String, dynamic>.from(decoded['powerIndex'] as Map),
              ),
              upgradePriorities:
                  ((decoded['upgradePriorities'] as List?) ?? const [])
                      .map((e) => UpgradeRecommendation.fromJson(
                          Map<String, dynamic>.from(e as Map)))
                      .toList(),
              milestones: MilestoneProjection.fromJson(
                Map<String, dynamic>.from(decoded['milestones'] as Map),
              ),
              viaNativeRust: true,
            );
          }
        }
      } catch (_) {
        // Fall through to identical Dart formula mirror.
      } finally {
        calloc.free(inputPtr);
      }
    }

    return _analyzeMirror(player, resources);
  }

  // Exact mathematical mirror of `engine/src/power_index.rs`, `upgrade_optimizer.rs`, `milestone_math.rs`.
  static const List<int> _coinsTable = [
    0, 0, 20, 55, 130, 270, 560, 1040, 1840, 3090, 4965, 7765,
  ];
  static const List<int> _ppTable = [
    0, 0, 20, 50, 100, 180, 310, 520, 860, 1410, 2300, 3740,
  ];

  double _roundOne(double v) => ((v.clamp(0.0, 100.0)) * 10).round() / 10.0;

  String _grade(double score) {
    if (score >= 92) return 'S+';
    if (score >= 84) return 'S';
    if (score >= 75) return 'A+';
    if (score >= 65) return 'A';
    if (score >= 52) return 'B';
    if (score >= 38) return 'C';
    return 'D';
  }

  FullAnalysisReport _analyzeMirror(
    PlayerProfileModel player,
    ResourcesModel resources,
  ) {
    final brawlers = player.brawlers;
    final owned = brawlers.isEmpty ? 1 : brawlers.length;
    final totalRoster = math.max(player.totalBrawlersInGame, 1);

    final p11Count = brawlers.where((b) => b.power >= 11).length;
    final hcCount = brawlers.where((b) => b.hasHypercharge).length;

    final readinessSum = brawlers.fold<double>(0, (acc, b) {
      final sp = math.min(b.ownedStarPowersCount, 2) / 2.0;
      final gd = math.min(b.ownedGadgetsCount, 2) / 2.0;
      final gr = math.min(b.gears.length, 2) / 2.0;
      return acc + (sp * 0.4) + (gd * 0.35) + (gr * 0.25);
    });
    final maxedDepth = _roundOne(
      ((p11Count / owned) * 55) +
          ((hcCount / owned) * 25) +
          ((readinessSum / owned) * 20),
    );

    final effSum = brawlers.fold<double>(0, (acc, b) {
      final expected = switch (b.power) {
        11 => 950.0,
        10 => 780.0,
        9 => 650.0,
        8 => 520.0,
        7 => 400.0,
        _ => 220.0,
      };
      return acc + (b.trophies / expected).clamp(0.0, 1.25) / 1.25;
    });
    final trophyEff = _roundOne((effSum / owned) * 100);

    final totalWins = player.threeVsThreeVictories +
        player.soloVictories +
        player.duoVictories;
    final modeScore = totalWins > 0
        ? ((player.threeVsThreeVictories / totalWins) / 0.72).clamp(0.0, 1.0) *
            100
        : 0.0;
    final volScore = (totalWins / 18000.0).clamp(0.0, 1.0) * 100;
    final eloScore = (player.rankedCurrentElo / 9000.0).clamp(0.0, 1.0) * 100;
    final mastery =
        _roundOne((modeScore * 0.35) + (volScore * 0.25) + (eloScore * 0.40));

    final completeness = _roundOne((brawlers.length / totalRoster) * 100);
    final overall = _roundOne(
      (maxedDepth * 0.35) +
          (trophyEff * 0.25) +
          (mastery * 0.25) +
          (completeness * 0.15),
    );

    final l11ByClass = <String, int>{};
    for (final b in brawlers.where((x) => x.power >= 11)) {
      final k = b.className.toLowerCase();
      l11ByClass[k] = (l11ByClass[k] ?? 0) + 1;
    }

    final upgrades = brawlers.where((b) => b.power < 11).map((b) {
      final lvl = b.power.clamp(1, 11);
      final coinsNeeded = _coinsTable[11] - _coinsTable[lvl];
      final ppNeeded = _ppTable[11] - _ppTable[lvl];
      final proximityPts = switch (b.power) {
        10 => 36.0,
        9 => 27.0,
        8 => 16.0,
        7 => 7.0,
        6 => 4.0,
        _ => 2.0,
      };
      final tSig = (b.trophies / 1000.0).clamp(0.05, 1.15);
      final pSig = (b.highestTrophies / 1000.0).clamp(0.05, 1.15);
      final historyPts = ((tSig * 0.65) + (pSig * 0.35)).clamp(0.05, 1.0) * 24.0;
      final metaNorm = ((b.metaWinRate - 45.0) / 13.0).clamp(0.1, 1.0);
      final metaPts = metaNorm * 18.0;
      final roleL11 = l11ByClass[b.className.toLowerCase()] ?? 0;
      final coveragePts = roleL11 == 0
          ? 10.0
          : roleL11 == 1
              ? 7.0
              : roleL11 == 2
                  ? 4.0
                  : 1.5;
      final hcBonus = b.hasHypercharge ? (b.power >= 9 ? 12.0 : 7.0) : 0.0;
      final spBonus = b.ownedStarPowersCount > 0 && b.power >= 9 ? 5.0 : 0.0;
      final score = _roundOne(
        proximityPts + historyPts + metaPts + coveragePts + hcBonus + spBonus,
      );
      final reason = (b.hasHypercharge && b.power == 10)
          ? 'HC_READY_ONE_STEP'
          : (b.power == 10 && b.trophies >= 550)
              ? 'LOW_COST_FINISHER'
              : (roleL11 <= 1 && b.power >= 9)
                  ? 'RANKED_COVERAGE_GAP'
                  : (b.hasHypercharge && b.power >= 9)
                      ? 'HYPERCHARGE_VALUE'
                      : (b.metaWinRate >= 53.5 && b.power >= 9)
                          ? 'META_RANKED_PRIORITY'
                          : b.trophies >= 700
                              ? 'HIGH_COMFORT_MAIN'
                              : 'ROSTER_DEPTH';
      return UpgradeRecommendation(
        id: b.id,
        name: b.name,
        currentPower: b.power,
        trophies: b.trophies,
        coinsNeeded: coinsNeeded,
        ppNeeded: ppNeeded,
        metaWeight: (b.metaWinRate * 10).round() / 10.0,
        priorityScore: score,
        affordableNow:
            coinsNeeded <= resources.coins && ppNeeded <= resources.powerPoints,
        reasonCode: reason,
      );
    }).toList()
      ..sort((a, b) => b.priorityScore.compareTo(a.priorityScore));

    const step = 5000;
    final nextTarget = ((player.trophies ~/ step) + 1) * step;
    final prevFloor = (player.trophies ~/ step) * step;
    final nextGoal = LandmarkGoal(
      targetTrophies: nextTarget,
      remaining: math.max(0, nextTarget - player.trophies),
      progressPercent: _roundOne(((player.trophies - prevFloor) / step) * 100),
      rewardHint: nextTarget % 10000 == 0
          ? 'Legendary Starr Drop'
          : 'Credits & Upgrade Coins',
    );

    final landmarks = [25000, 50000, 75000, 85000, 90000, 100000, 110000]
        .where((t) => t > player.trophies)
        .take(3)
        .map(
          (t) => LandmarkGoal(
            targetTrophies: t,
            remaining: t - player.trophies,
            progressPercent: _roundOne((player.trophies / t) * 100),
            rewardHint: t == 100000
                ? 'Prestige Legendary Drop'
                : 'Hypercharge / Legendary Drop',
          ),
        )
        .toList();

    final avgTrophies = brawlers.isEmpty
        ? 0
        : (brawlers.fold<int>(0, (s, b) => s + b.trophies) ~/ brawlers.length);
    final easyPush = brawlers
        .where((b) => b.power >= 9 && b.trophies < 1000)
        .map((b) {
          final powerFloor = b.power == 11 ? 950 : (b.power == 10 ? 820 : 700);
          final target = math.min(1000, math.max(avgTrophies, powerFloor));
          if (target <= b.trophies) return null;
          final rawGap = target - b.trophies;
          final gain = (rawGap * (b.hasHypercharge ? 1.15 : 1.0)).round();
          final diff = (b.power >= 11 && b.trophies < 750)
              ? 'TRIVIAL'
              : (b.power >= 10 && b.trophies < 800)
                  ? 'EASY'
                  : 'MODERATE';
          return EasyPushCandidate(
            id: b.id,
            name: b.name,
            power: b.power,
            trophies: b.trophies,
            accountAverageTrophies: avgTrophies,
            gainPotential: math.min(600, gain),
            difficultyLabel: diff,
          );
        })
        .whereType<EasyPushCandidate>()
        .toList()
      ..sort((a, b) {
        final byPower = b.power.compareTo(a.power);
        if (byPower != 0) return byPower;
        return b.gainPotential.compareTo(a.gainPotential);
      });

    return FullAnalysisReport(
      powerIndex: PowerIndexReport(
        overallScore: overall,
        maxedDepth: maxedDepth,
        trophyEfficiency: trophyEff,
        competitiveMastery: mastery,
        collectionCompleteness: completeness,
        power11Count: p11Count,
        hyperchargeCount: hcCount,
        grade: _grade(overall),
      ),
      upgradePriorities: upgrades.take(10).toList(),
      milestones: MilestoneProjection(
        currentTrophies: player.trophies,
        highestTrophies: player.highestTrophies,
        nextRewardTier: nextGoal,
        majorLandmarks: landmarks,
        easyPushBrawlers: easyPush.take(8).toList(),
      ),
      viaNativeRust: false,
    );
  }
}
