// Accurate Trophy Road milestones (0 -> 100,000+ in realistic 100/200/500/1000-trophy intervals),
// Fame progression tiers, and Starr Road unlock catalog builders.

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
  final String rewardType; // 'starr_drop' | 'legendary_drop' | 'credits' | 'coins' | 'pp' | 'hc_drop' | 'brawler'
  final String rewardLabelFa;
  final String rewardLabelEn;
  final String amountLabel;
  final String iconUrl;
  final bool isMajor;
}

class FameTierInfo {
  const FameTierInfo({
    required this.tierName,
    required this.minPoints,
    required this.nextTierName,
    required this.nextPoints,
    required this.progress,
    required this.emblemUrl,
  });

  final String tierName;
  final int minPoints;
  final String nextTierName;
  final int nextPoints;
  final double progress; // 0..1
  final String emblemUrl;
}

class ProgressionData {
  ProgressionData._();

  static const String _boxCommon = 'https://cdn.brawlify.com/boxes/regular/1.png';
  static const String _boxRare = 'https://cdn.brawlify.com/boxes/regular/2.png';
  static const String _boxEpic = 'https://cdn.brawlify.com/boxes/regular/4.png';
  static const String _boxLegend = 'https://cdn.brawlify.com/boxes/regular/5.png';
  static const String _recordGold = 'https://cdn.brawlify.com/records/regular/11.png';
  static const String _recordMaster = 'https://cdn.brawlify.com/records/regular/12.png';

  /// Generates a realistic Trophy Road progression sequence without coarse 20k jumps.
  static List<TrophyRoadMilestone> buildTrophyRoadMilestones() {
    final list = <TrophyRoadMilestone>[];
    // Early rapid cadence (100 - 1,000)
    for (var t = 100; t <= 1000; t += 100) {
      list.add(_milestoneAt(t));
    }
    // Mid-early cadence (1,200 - 5,000)
    for (var t = 1200; t <= 5000; t += 200) {
      list.add(_milestoneAt(t));
    }
    // Core cadence (5,500 - 50,000)
    for (var t = 5500; t <= 50000; t += 500) {
      list.add(_milestoneAt(t));
    }
    // High trophy cadence (51,000 - 105,000) in 1,000-trophy intervals with 500-steps around 80k-90k
    for (var t = 51000; t <= 105000; t += (t >= 75000 && t < 95000 ? 500 : 1000)) {
      list.add(_milestoneAt(t));
    }
    return list;
  }

  static TrophyRoadMilestone _milestoneAt(int t) {
    if (t % 10000 == 0) {
      return TrophyRoadMilestone(
        trophies: t,
        rewardType: 'hc_drop',
        rewardLabelFa: 'هایپرشارژ دراپ / دراپ افسانه‌ای',
        rewardLabelEn: 'Hypercharge / Legendary Drop',
        amountLabel: 'x1',
        iconUrl: _boxLegend,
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
        iconUrl: _boxLegend,
        isMajor: true,
      );
    }
    if (t % 2000 == 0) {
      return TrophyRoadMilestone(
        trophies: t,
        rewardType: 'credits',
        rewardLabelFa: 'کردیت تروفی رود',
        rewardLabelEn: 'Trophy Road Credits',
        amountLabel: t >= 50000 ? '200' : '150',
        iconUrl: _recordGold,
        isMajor: true,
      );
    }
    if (t % 1000 == 0) {
      return TrophyRoadMilestone(
        trophies: t,
        rewardType: 'starr_drop',
        rewardLabelFa: 'باکس میتیک / استار دراپ',
        rewardLabelEn: 'Mythic Starr Drop',
        amountLabel: 'x1',
        iconUrl: _boxEpic,
        isMajor: true,
      );
    }
    if (t % 500 == 0) {
      final isCoins = (t ~/ 500).isOdd;
      return TrophyRoadMilestone(
        trophies: t,
        rewardType: isCoins ? 'coins' : 'pp',
        rewardLabelFa: isCoins ? 'سکه تروفی رود' : 'پاور پوینت',
        rewardLabelEn: isCoins ? 'Trophy Road Coins' : 'Power Points',
        amountLabel: isCoins ? '300' : '120',
        iconUrl: isCoins ? _boxCommon : _boxRare,
      );
    }
    return TrophyRoadMilestone(
      trophies: t,
      rewardType: 'starr_drop',
      rewardLabelFa: 'استار دراپ',
      rewardLabelEn: 'Starr Drop',
      amountLabel: 'x1',
      iconUrl: _boxRare,
    );
  }

  static ({
    TrophyRoadMilestone previous,
    TrophyRoadMilestone next,
    List<TrophyRoadMilestone> window,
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
    final start = (prevIdx - 2).clamp(0, all.length - 1);
    final end = (nextIdx + 6).clamp(start + 1, all.length);
    return (
      previous: prev,
      next: next,
      window: all.sublist(start, end),
      progress: prog,
    );
  }

  /// Resolves Fame tier threshold progress strictly from live Fame points & tier label.
  static FameTierInfo resolveFameProgress(String tierName, int points) {
    const tiers = <({String name, int start, int end, String icon})>[
      (name: 'Global Fame I', start: 0, end: 2000, icon: _boxCommon),
      (name: 'Global Fame II', start: 2000, end: 4000, icon: _boxCommon),
      (name: 'Global Fame III', start: 4000, end: 6000, icon: _boxCommon),
      (name: 'Lunar Fame I', start: 6000, end: 9200, icon: _boxRare),
      (name: 'Lunar Fame II', start: 9200, end: 12400, icon: _boxRare),
      (name: 'Lunar Fame III', start: 12400, end: 15600, icon: _boxRare),
      (name: 'Martian Fame I', start: 15600, end: 20400, icon: _boxEpic),
      (name: 'Martian Fame II', start: 20400, end: 25200, icon: _boxEpic),
      (name: 'Martian Fame III', start: 25200, end: 30000, icon: _boxEpic),
      (name: 'Saturnian Fame I', start: 30000, end: 36400, icon: _boxEpic),
      (name: 'Saturnian Fame II', start: 36400, end: 42800, icon: _boxEpic),
      (name: 'Saturnian Fame III', start: 42800, end: 49200, icon: _boxEpic),
      (name: 'Solar Fame I', start: 49200, end: 57200, icon: _recordGold),
      (name: 'Solar Fame II', start: 57200, end: 65200, icon: _recordGold),
      (name: 'Solar Fame III', start: 65200, end: 81200, icon: _recordGold),
      (name: 'Meteoric Fame I', start: 81200, end: 93200, icon: _boxLegend),
      (name: 'Meteoric Fame II', start: 93200, end: 105200, icon: _boxLegend),
      (name: 'Meteoric Fame III', start: 105200, end: 121200, icon: _boxLegend),
      (name: 'Alien Fame I', start: 121200, end: 141200, icon: _recordMaster),
      (name: 'Alien Fame II', start: 141200, end: 161200, icon: _recordMaster),
      (name: 'Alien Fame III', start: 161200, end: 200000, icon: _recordMaster),
    ];

    final matched = tiers.firstWhere(
      (t) => t.name.toLowerCase() == tierName.trim().toLowerCase(),
      orElse: () => tiers.lastWhere(
        (t) => points >= t.start,
        orElse: () => tiers.first,
      ),
    );
    final idx = tiers.indexOf(matched);
    final nextTier = idx < tiers.length - 1 ? tiers[idx + 1] : matched;
    final span = (matched.end - matched.start).clamp(1, 100000);
    final prog = ((points - matched.start) / span).clamp(0.0, 1.0);
    return FameTierInfo(
      tierName: tierName.isNotEmpty ? tierName : matched.name,
      minPoints: matched.start,
      nextTierName: nextTier.name,
      nextPoints: matched.end,
      progress: prog,
      emblemUrl: matched.icon,
    );
  }
}
