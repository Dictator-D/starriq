import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/starriq_models.dart';

/// Persisted snapshot of real player trophies & brawler progress.
class AccountSnapshotRecord {
  const AccountSnapshotRecord({
    required this.timestamp,
    required this.trophies,
    required this.highestTrophies,
    required this.threeVsThreeWins,
    required this.soloWins,
    required this.duoWins,
    required this.brawlerTrophies,
  });

  final String timestamp;
  final int trophies;
  final int highestTrophies;
  final int threeVsThreeWins;
  final int soloWins;
  final int duoWins;
  final Map<String, int> brawlerTrophies;

  factory AccountSnapshotRecord.fromJson(Map<String, dynamic> json) =>
      AccountSnapshotRecord(
        timestamp: (json['timestamp'] as String?) ?? '',
        trophies: (json['trophies'] as num?)?.toInt() ?? 0,
        highestTrophies: (json['highestTrophies'] as num?)?.toInt() ?? 0,
        threeVsThreeWins: (json['threeVsThreeWins'] as num?)?.toInt() ?? 0,
        soloWins: (json['soloWins'] as num?)?.toInt() ?? 0,
        duoWins: (json['duoWins'] as num?)?.toInt() ?? 0,
        brawlerTrophies: ((json['brawlerTrophies'] as Map?) ?? const {})
            .map((k, v) => MapEntry(k.toString(), (v as num?)?.toInt() ?? 0)),
      );

  Map<String, dynamic> toJson() => {
        'timestamp': timestamp,
        'trophies': trophies,
        'highestTrophies': highestTrophies,
        'threeVsThreeWins': threeVsThreeWins,
        'soloWins': soloWins,
        'duoWins': duoWins,
        'brawlerTrophies': brawlerTrophies,
      };
}

class RealHistoryStats {
  const RealHistoryStats({
    required this.totalStoredMatches,
    required this.totalSnapshots,
    required this.sessionTrophyDelta,
    required this.netBattleTrophyDelta,
    required this.recentResults,
    required this.winRate,
    required this.currentStreak,
    required this.tiltStatus,
    this.nemesisBrawlerId,
    this.nemesisName,
    this.nemesisLosses = 0,
    this.nemesisEncounters = 0,
    this.nemesisPortraitUrl,
    this.modeBreakdown = const [],
  });

  final int totalStoredMatches;
  final int totalSnapshots;
  final int sessionTrophyDelta;
  final int netBattleTrophyDelta;
  final List<String> recentResults; // 'W' | 'L' | 'D', newest first
  final double winRate;
  final int currentStreak; // positive = win streak, negative = loss streak
  final String tiltStatus; // LOCKED_IN | STABLE | TILT_WARNING | HIGH_TILT
  final int? nemesisBrawlerId;
  final String? nemesisName;
  final int nemesisLosses;
  final int nemesisEncounters;
  final String? nemesisPortraitUrl;
  final List<ModeMasteryModel> modeBreakdown;

  static const RealHistoryStats empty = RealHistoryStats(
    totalStoredMatches: 0,
    totalSnapshots: 0,
    sessionTrophyDelta: 0,
    netBattleTrophyDelta: 0,
    recentResults: [],
    winRate: 0,
    currentStreak: 0,
    tiltStatus: 'STABLE',
  );

  Map<String, dynamic> toSummaryJson() => {
        'matchesAnalyzed': totalStoredMatches > 25 ? 25 : totalStoredMatches,
        'recentResults': recentResults,
        'winRate': winRate,
        'currentStreak': currentStreak,
        'tiltStatus': tiltStatus,
        'netTrophyDelta': netBattleTrophyDelta,
        if (nemesisName != null) 'nemesisName': nemesisName,
        if (nemesisBrawlerId != null) 'nemesisBrawlerId': nemesisBrawlerId,
        if (nemesisLosses > 0) 'nemesisLosses': nemesisLosses,
      };
}

/// Device-local persistence store for player trophy snapshots and deduplicated battlelog history.
class HistoryStore {
  static String _keyForTag(String tag) =>
      'starriq_history_v1_${tag.replaceAll('#', '').trim().toUpperCase()}';

  Future<({List<AccountSnapshotRecord> snapshots, List<BattleLogEntryModel> battles})>
      load(String tag) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyForTag(tag));
    if (raw == null || raw.isEmpty) {
      return (snapshots: <AccountSnapshotRecord>[], battles: <BattleLogEntryModel>[]);
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final snapshots = ((decoded['snapshots'] as List?) ?? const [])
          .map((e) => AccountSnapshotRecord.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      final battles = ((decoded['battles'] as List?) ?? const [])
          .map((e) => BattleLogEntryModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      return (snapshots: snapshots, battles: battles);
    } catch (_) {
      return (snapshots: <AccountSnapshotRecord>[], battles: <BattleLogEntryModel>[]);
    }
  }

  Future<void> clear(String tag) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyForTag(tag));
  }

  /// Appends a snapshot & merges new battlelog matches deduplicated strictly by `battleTime`.
  Future<RealHistoryStats> recordAndCompute({
    required PlayerProfileModel player,
    required List<BattleLogEntryModel> incomingBattles,
  }) async {
    if (player.isDemo || player.tag.trim().isEmpty) {
      return RealHistoryStats.empty;
    }

    final existing = await load(player.tag);
    final snapshots = List<AccountSnapshotRecord>.from(existing.snapshots);

    // Record trophy & brawler progress snapshot (skip duplicate unchanged snapshot within 2 min)
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final shouldAddSnapshot = snapshots.isEmpty ||
        snapshots.last.trophies != player.trophies ||
        snapshots.last.threeVsThreeWins != player.threeVsThreeVictories ||
        (DateTime.tryParse(snapshots.last.timestamp)
                ?.difference(DateTime.now().toUtc())
                .abs()
                .inMinutes ??
            999) >=
            10;

    if (shouldAddSnapshot) {
      snapshots.add(
        AccountSnapshotRecord(
          timestamp: nowIso,
          trophies: player.trophies,
          highestTrophies: player.highestTrophies,
          threeVsThreeWins: player.threeVsThreeVictories,
          soloWins: player.soloVictories,
          duoWins: player.duoVictories,
          brawlerTrophies: {
            for (final b in player.brawlers) '${b.id}': b.trophies,
          },
        ),
      );
      if (snapshots.length > 120) {
        snapshots.removeRange(0, snapshots.length - 120);
      }
    }

    // Deduplicate battles strictly by `battleTime`, newest first
    final byTime = <String, BattleLogEntryModel>{};
    for (final b in existing.battles) {
      if (b.battleTime.isNotEmpty) byTime[b.battleTime] = b;
    }
    for (final b in incomingBattles) {
      if (b.battleTime.isNotEmpty) byTime[b.battleTime] = b;
    }
    final mergedBattles = byTime.values.toList()
      ..sort((a, b) => b.battleTime.compareTo(a.battleTime));
    if (mergedBattles.length > 250) {
      mergedBattles.removeRange(250, mergedBattles.length);
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keyForTag(player.tag),
      jsonEncode({
        'snapshots': snapshots.map((s) => s.toJson()).toList(),
        'battles': mergedBattles.map((b) => b.toJson()).toList(),
      }),
    );

    return computeStats(snapshots: snapshots, battles: mergedBattles);
  }

  RealHistoryStats computeStats({
    required List<AccountSnapshotRecord> snapshots,
    required List<BattleLogEntryModel> battles,
  }) {
    final sessionDelta = snapshots.length >= 2
        ? snapshots.last.trophies - snapshots.first.trophies
        : 0;

    if (battles.isEmpty) {
      return RealHistoryStats(
        totalStoredMatches: 0,
        totalSnapshots: snapshots.length,
        sessionTrophyDelta: sessionDelta,
        netBattleTrophyDelta: 0,
        recentResults: const [],
        winRate: 0,
        currentStreak: 0,
        tiltStatus: 'STABLE',
      );
    }

    final recent = battles.take(25).toList();
    final recentResults = recent
        .take(12)
        .map((b) => b.result == 'victory'
            ? 'W'
            : b.result == 'draw'
                ? 'D'
                : 'L')
        .toList();

    final wins = recent.where((b) => b.result == 'victory').length;
    final losses = recent.where((b) => b.result == 'defeat').length;
    final decided = wins + losses;
    final winRate =
        decided > 0 ? double.parse(((wins / decided) * 100).toStringAsFixed(1)) : 0.0;

    var streak = 0;
    final firstRes = recent.first.result;
    if (firstRes == 'victory' || firstRes == 'defeat') {
      final step = firstRes == 'victory' ? 1 : -1;
      for (final b in recent) {
        if (b.result == firstRes) {
          streak += step;
        } else {
          break;
        }
      }
    }

    final netBattleDelta =
        recent.fold<int>(0, (sum, b) => sum + b.trophyChange);

    final tiltScore = ((100 - winRate) * 0.55 +
            (streak < 0 ? -streak * 12.0 : 0.0) -
            (streak > 0 ? streak * 4.0 : 0.0))
        .clamp(0.0, 100.0);
    final tiltStatus = tiltScore < 24
        ? 'LOCKED_IN'
        : tiltScore < 48
            ? 'STABLE'
            : tiltScore < 72
                ? 'TILT_WARNING'
                : 'HIGH_TILT';

    // True Nemesis: enemy brawler user loses to most often across stored battles (up to 50)
    final nemesisLoss = <int, int>{};
    final nemesisEnc = <int, int>{};
    final nemesisName = <int, String>{};
    for (final battle in battles.take(50)) {
      final seenInMatch = <int>{};
      for (final enemy in battle.enemyBrawlers) {
        if (enemy.brawlerId <= 0 || seenInMatch.contains(enemy.brawlerId)) {
          continue;
        }
        seenInMatch.add(enemy.brawlerId);
        nemesisEnc[enemy.brawlerId] = (nemesisEnc[enemy.brawlerId] ?? 0) + 1;
        nemesisName[enemy.brawlerId] =
            enemy.brawlerName.isNotEmpty ? enemy.brawlerName : 'Brawler';
        if (battle.result == 'defeat') {
          nemesisLoss[enemy.brawlerId] = (nemesisLoss[enemy.brawlerId] ?? 0) + 1;
        }
      }
    }
    int? topNemId;
    var topNemLosses = 0;
    nemesisLoss.forEach((id, count) {
      if (count > topNemLosses) {
        topNemLosses = count;
        topNemId = id;
      }
    });

    // Mode breakdown
    final modeMatches = <String, int>{};
    final modeWins = <String, int>{};
    final modeTopBrawler = <String, String>{};
    for (final b in battles.take(50)) {
      final m = b.mode;
      modeMatches[m] = (modeMatches[m] ?? 0) + 1;
      if (b.result == 'victory') {
        modeWins[m] = (modeWins[m] ?? 0) + 1;
        if (b.userBrawlerName.isNotEmpty) {
          modeTopBrawler[m] = b.userBrawlerName;
        }
      } else {
        modeTopBrawler.putIfAbsent(m, () => b.userBrawlerName);
      }
    }
    final modeBreakdown = modeMatches.entries.map((e) {
      final w = modeWins[e.key] ?? 0;
      final wr = double.parse(((w / e.value) * 100).toStringAsFixed(1));
      return ModeMasteryModel(
        mode: e.key,
        matches: e.value,
        wins: w,
        winRate: wr,
        ciLow: (wr - 12).clamp(0.0, 100.0),
        ciHigh: (wr + 12).clamp(0.0, 100.0),
        strongestBrawler: modeTopBrawler[e.key] ?? '',
        masteryScore: (wr * 0.9).roundToDouble(),
      );
    }).toList()
      ..sort((a, b) => b.matches.compareTo(a.matches));

    return RealHistoryStats(
      totalStoredMatches: battles.length,
      totalSnapshots: snapshots.length,
      sessionTrophyDelta: sessionDelta == 0 ? netBattleDelta : sessionDelta,
      netBattleTrophyDelta: netBattleDelta,
      recentResults: recentResults,
      winRate: winRate,
      currentStreak: streak,
      tiltStatus: tiltStatus,
      nemesisBrawlerId: topNemId,
      nemesisName: topNemId != null ? nemesisName[topNemId] : null,
      nemesisLosses: topNemLosses,
      nemesisEncounters: topNemId != null ? (nemesisEnc[topNemId] ?? 0) : 0,
      nemesisPortraitUrl: topNemId != null
          ? 'https://cdn.brawlify.com/brawlers/borderless/$topNemId.png'
          : null,
      modeBreakdown: modeBreakdown,
    );
  }
}
