// Immutable domain models for the StarrIQ tactical ecosystem.

class EquipmentItem {
  const EquipmentItem({
    required this.id,
    required this.name,
    required this.imageUrl,
    this.owned = true,
    this.level = 3,
  });

  final int id;
  final String name;
  final String imageUrl;
  final bool owned;
  final int level;

  factory EquipmentItem.fromJson(Map<String, dynamic> json) => EquipmentItem(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: (json['name'] as String?) ?? '',
        imageUrl: (json['imageUrl'] as String?) ?? '',
        owned: (json['owned'] as bool?) ?? true,
        level: (json['level'] as num?)?.toInt() ?? 3,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'imageUrl': imageUrl,
        'owned': owned,
        'level': level,
      };
}

class BrawlerModel {
  const BrawlerModel({
    required this.id,
    required this.name,
    required this.power,
    required this.rank,
    required this.trophies,
    required this.highestTrophies,
    required this.hasHypercharge,
    required this.className,
    required this.rarityName,
    required this.rarityColor,
    required this.portraitUrl,
    required this.borderedUrl,
    required this.pinUrl,
    required this.starPowers,
    required this.gadgets,
    required this.gears,
    required this.metaWinRate,
    this.prestigeLevel = 0,
    this.currentWinStreak = 0,
  });

  final int id;
  final String name;
  final int power;
  final int rank;
  final int trophies;
  final int highestTrophies;
  final bool hasHypercharge;
  final String className;
  final String rarityName;
  final String rarityColor;
  final String portraitUrl;
  final String borderedUrl;
  final String pinUrl;
  final List<EquipmentItem> starPowers;
  final List<EquipmentItem> gadgets;
  final List<EquipmentItem> gears;
  final double metaWinRate;
  final int prestigeLevel;
  final int currentWinStreak;

  int get ownedStarPowersCount => starPowers.where((s) => s.owned).length;
  int get ownedGadgetsCount => gadgets.where((g) => g.owned).length;

  factory BrawlerModel.fromJson(Map<String, dynamic> json) => BrawlerModel(
        id: (json['id'] as num?)?.toInt() ?? 16000000,
        name: (json['name'] as String?) ?? 'Brawler',
        power: (json['power'] as num?)?.toInt() ?? 1,
        rank: (json['rank'] as num?)?.toInt() ?? 1,
        trophies: (json['trophies'] as num?)?.toInt() ?? 0,
        highestTrophies: (json['highestTrophies'] as num?)?.toInt() ?? 0,
        hasHypercharge: (json['hasHypercharge'] as bool?) ?? false,
        className: (json['className'] as String?) ?? 'Damage Dealer',
        rarityName: (json['rarityName'] as String?) ?? 'Epic',
        rarityColor: (json['rarityColor'] as String?) ?? '#D850FF',
        portraitUrl: (json['portraitUrl'] as String?) ??
            'https://cdn.brawlify.com/brawlers/borderless/16000000.png',
        borderedUrl: (json['borderedUrl'] as String?) ??
            'https://cdn.brawlify.com/brawlers/borders/16000000.png',
        pinUrl: (json['pinUrl'] as String?) ??
            'https://cdn.brawlify.com/brawlers/emoji/16000000.png',
        starPowers: ((json['starPowers'] as List?) ?? const [])
            .map((e) => EquipmentItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        gadgets: ((json['gadgets'] as List?) ?? const [])
            .map((e) => EquipmentItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        gears: ((json['gears'] as List?) ?? const [])
            .map((e) => EquipmentItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        metaWinRate: (json['metaWinRate'] as num?)?.toDouble() ?? 50.5,
        prestigeLevel: (json['prestigeLevel'] as num?)?.toInt() ?? 0,
        currentWinStreak: (json['currentWinStreak'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'power': power,
        'rank': rank,
        'trophies': trophies,
        'highestTrophies': highestTrophies,
        'hasHypercharge': hasHypercharge,
        'className': className,
        'rarityName': rarityName,
        'rarityColor': rarityColor,
        'portraitUrl': portraitUrl,
        'borderedUrl': borderedUrl,
        'pinUrl': pinUrl,
        'starPowers': starPowers.map((e) => e.toJson()).toList(),
        'gadgets': gadgets.map((e) => e.toJson()).toList(),
        'gears': gears.map((e) => e.toJson()).toList(),
        'metaWinRate': metaWinRate,
        'prestigeLevel': prestigeLevel,
        'currentWinStreak': currentWinStreak,
      };
}

class BattleCardModel {
  const BattleCardModel({
    required this.favoriteBrawlerId,
    required this.favoriteBrawlerName,
    required this.favoriteBrawlerUrl,
    required this.iconSlot1Url,
    required this.iconSlot2Url,
    required this.pinUrl,
    required this.title,
  });

  final int favoriteBrawlerId;
  final String favoriteBrawlerName;
  final String favoriteBrawlerUrl;
  final String iconSlot1Url;
  final String iconSlot2Url;
  final String pinUrl;
  final String title;

  BattleCardModel copyWith({String? title}) => BattleCardModel(
        favoriteBrawlerId: favoriteBrawlerId,
        favoriteBrawlerName: favoriteBrawlerName,
        favoriteBrawlerUrl: favoriteBrawlerUrl,
        iconSlot1Url: iconSlot1Url,
        iconSlot2Url: iconSlot2Url,
        pinUrl: pinUrl,
        title: title ?? this.title,
      );

  factory BattleCardModel.fromJson(Map<String, dynamic> json) => BattleCardModel(
        favoriteBrawlerId: (json['favoriteBrawlerId'] as num?)?.toInt() ?? 16000000,
        favoriteBrawlerName: (json['favoriteBrawlerName'] as String?) ?? '',
        favoriteBrawlerUrl: (json['favoriteBrawlerUrl'] as String?) ?? '',
        iconSlot1Url: (json['iconSlot1Url'] as String?) ?? '',
        iconSlot2Url: (json['iconSlot2Url'] as String?) ?? '',
        pinUrl: (json['pinUrl'] as String?) ?? '',
        title: (json['title'] as String?) ?? '',
      );

  Map<String, dynamic> toJson() => {
        'favoriteBrawlerId': favoriteBrawlerId,
        'favoriteBrawlerName': favoriteBrawlerName,
        'favoriteBrawlerUrl': favoriteBrawlerUrl,
        'iconSlot1Url': iconSlot1Url,
        'iconSlot2Url': iconSlot2Url,
        'pinUrl': pinUrl,
        'title': title,
      };
}

class ClubModel {
  const ClubModel({
    required this.tag,
    required this.name,
    required this.badgeUrl,
  });

  final String tag;
  final String name;
  final String badgeUrl;

  factory ClubModel.fromJson(Map<String, dynamic> json) => ClubModel(
        tag: (json['tag'] as String?) ?? '',
        name: (json['name'] as String?) ?? '',
        badgeUrl: (json['badgeUrl'] as String?) ?? '',
      );

  Map<String, dynamic> toJson() => {
        'tag': tag,
        'name': name,
        'badgeUrl': badgeUrl,
      };
}

class ResourcesModel {
  const ResourcesModel({
    required this.gems,
    required this.coins,
    required this.powerPoints,
    required this.bling,
    this.updatedAt,
  });

  final int gems;
  final int coins;
  final int powerPoints;
  final int bling;
  final String? updatedAt;

  static const ResourcesModel empty = ResourcesModel(
    gems: 0,
    coins: 0,
    powerPoints: 0,
    bling: 0,
  );

  bool get hasValues => gems > 0 || coins > 0 || powerPoints > 0 || bling > 0;

  ResourcesModel copyWith({
    int? gems,
    int? coins,
    int? powerPoints,
    int? bling,
    String? updatedAt,
  }) =>
      ResourcesModel(
        gems: gems ?? this.gems,
        coins: coins ?? this.coins,
        powerPoints: powerPoints ?? this.powerPoints,
        bling: bling ?? this.bling,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  factory ResourcesModel.fromJson(Map<String, dynamic> json) => ResourcesModel(
        gems: (json['gems'] as num?)?.toInt() ?? 0,
        coins: (json['coins'] as num?)?.toInt() ?? 0,
        powerPoints: (json['powerPoints'] as num?)?.toInt() ?? 0,
        bling: (json['bling'] as num?)?.toInt() ?? 0,
        updatedAt: json['updatedAt'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'gems': gems,
        'coins': coins,
        'powerPoints': powerPoints,
        'bling': bling,
        if (updatedAt != null) 'updatedAt': updatedAt,
      };
}

class ProgressAlertEventModel {
  const ProgressAlertEventModel({
    required this.kind,
    required this.titleFa,
    required this.titleEn,
    required this.bodyFa,
    required this.bodyEn,
    required this.route,
    this.brawlerId,
    this.brawlerName,
    this.newLevel,
  });

  final String kind;
  final String titleFa;
  final String titleEn;
  final String bodyFa;
  final String bodyEn;
  final String route;
  final int? brawlerId;
  final String? brawlerName;
  final int? newLevel;

  factory ProgressAlertEventModel.fromJson(Map<String, dynamic> json) =>
      ProgressAlertEventModel(
        kind: (json['kind'] as String?) ?? 'progress',
        titleFa: (json['titleFa'] as String?) ?? '',
        titleEn: (json['titleEn'] as String?) ?? '',
        bodyFa: (json['bodyFa'] as String?) ?? '',
        bodyEn: (json['bodyEn'] as String?) ?? '',
        route: (json['route'] as String?) ?? 'dashboard',
        brawlerId: (json['brawlerId'] as num?)?.toInt(),
        brawlerName: json['brawlerName'] as String?,
        newLevel: (json['newLevel'] as num?)?.toInt(),
      );
}

class PlayerProfileModel {
  const PlayerProfileModel({
    required this.tag,
    required this.name,
    required this.nameColor,
    required this.iconUrl,
    required this.trophies,
    required this.highestTrophies,
    required this.threeVsThreeVictories,
    required this.soloVictories,
    required this.duoVictories,
    required this.rankedCurrentTier,
    required this.rankedCurrentElo,
    this.rankedCurrentRankId,
    required this.rankedHighestTier,
    required this.rankedHighestElo,
    this.rankedHighestRankId,
    required this.rankedCurrentEmblemUrl,
    required this.rankedHighestEmblemUrl,
    required this.fameTier,
    this.famePoints = 0,
    required this.fameEmblemUrl,
    required this.prestigeCount,
    required this.prestigeEmblemUrl,
    required this.battleCard,
    required this.totalBrawlersInGame,
    required this.ownedBrawlersCount,
    required this.power11Count,
    required this.hyperchargeCount,
    this.maxWinStreak = 0,
    required this.brawlers,
    this.progressEvents = const [],
    required this.fetchedAt,
    this.club,
    this.isDemo = false,
  });

  final String tag;
  final String name;
  final String nameColor;
  final String iconUrl;
  final int trophies;
  final int highestTrophies;
  final int threeVsThreeVictories;
  final int soloVictories;
  final int duoVictories;
  final ClubModel? club;
  final String rankedCurrentTier;
  final int rankedCurrentElo;
  final int? rankedCurrentRankId;
  final String rankedHighestTier;
  final int rankedHighestElo;
  final int? rankedHighestRankId;
  final String rankedCurrentEmblemUrl;
  final String rankedHighestEmblemUrl;
  final String fameTier;
  final int famePoints;
  final String fameEmblemUrl;
  final int prestigeCount;
  final String prestigeEmblemUrl;
  final BattleCardModel battleCard;
  final int totalBrawlersInGame;
  final int ownedBrawlersCount;
  final int power11Count;
  final int hyperchargeCount;
  final int maxWinStreak;
  final List<BrawlerModel> brawlers;
  final List<ProgressAlertEventModel> progressEvents;
  final String fetchedAt;
  final bool isDemo;

  PlayerProfileModel copyWith({
    String? rankedCurrentTier,
    String? fameTier,
    int? famePoints,
    int? prestigeCount,
    BattleCardModel? battleCard,
  }) =>
      PlayerProfileModel(
        tag: tag,
        name: name,
        nameColor: nameColor,
        iconUrl: iconUrl,
        trophies: trophies,
        highestTrophies: highestTrophies,
        threeVsThreeVictories: threeVsThreeVictories,
        soloVictories: soloVictories,
        duoVictories: duoVictories,
        club: club,
        rankedCurrentTier: rankedCurrentTier ?? this.rankedCurrentTier,
        rankedCurrentElo: rankedCurrentElo,
        rankedCurrentRankId: rankedCurrentRankId,
        rankedHighestTier: rankedHighestTier,
        rankedHighestElo: rankedHighestElo,
        rankedHighestRankId: rankedHighestRankId,
        rankedCurrentEmblemUrl: rankedCurrentEmblemUrl,
        rankedHighestEmblemUrl: rankedHighestEmblemUrl,
        fameTier: fameTier ?? this.fameTier,
        famePoints: famePoints ?? this.famePoints,
        fameEmblemUrl: fameEmblemUrl,
        prestigeCount: prestigeCount ?? this.prestigeCount,
        prestigeEmblemUrl: prestigeEmblemUrl,
        battleCard: battleCard ?? this.battleCard,
        totalBrawlersInGame: totalBrawlersInGame,
        ownedBrawlersCount: ownedBrawlersCount,
        power11Count: power11Count,
        hyperchargeCount: hyperchargeCount,
        maxWinStreak: maxWinStreak,
        brawlers: brawlers,
        progressEvents: progressEvents,
        fetchedAt: fetchedAt,
        isDemo: isDemo,
      );

  factory PlayerProfileModel.fromJson(Map<String, dynamic> json) {
    final rankedRaw = json['ranked'];
    final ranked = rankedRaw is Map ? Map<String, dynamic>.from(rankedRaw) : <String, dynamic>{};
    final fameRaw = json['fame'];
    final fame = fameRaw is Map ? Map<String, dynamic>.from(fameRaw) : <String, dynamic>{};
    final prestigeRaw = json['prestige'];
    final prestige = prestigeRaw is Map ? Map<String, dynamic>.from(prestigeRaw) : <String, dynamic>{};
    final clubRaw = json['club'];
    final club = clubRaw is Map && ((clubRaw['name'] as String?) ?? '').isNotEmpty
        ? ClubModel.fromJson(Map<String, dynamic>.from(clubRaw))
        : null;
    final battleCard =
        Map<String, dynamic>.from((json['battleCard'] as Map?) ?? {});
    return PlayerProfileModel(
      tag: (json['tag'] as String?) ?? '',
      name: (json['name'] as String?) ?? 'Player',
      nameColor: (json['nameColor'] as String?) ?? '#F1F5F9',
      iconUrl: (json['iconUrl'] as String?) ?? '',
      trophies: (json['trophies'] as num?)?.toInt() ?? 0,
      highestTrophies: (json['highestTrophies'] as num?)?.toInt() ?? 0,
      threeVsThreeVictories:
          (json['threeVsThreeVictories'] as num?)?.toInt() ?? 0,
      soloVictories: (json['soloVictories'] as num?)?.toInt() ?? 0,
      duoVictories: (json['duoVictories'] as num?)?.toInt() ?? 0,
      club: club,
      rankedCurrentTier: (ranked['currentTier'] as String?) ?? '',
      rankedCurrentElo: (ranked['currentElo'] as num?)?.toInt() ?? 0,
      rankedCurrentRankId: (ranked['currentRankId'] as num?)?.toInt(),
      rankedHighestTier: (ranked['highestTier'] as String?) ?? '',
      rankedHighestElo: (ranked['highestElo'] as num?)?.toInt() ?? 0,
      rankedHighestRankId: (ranked['highestRankId'] as num?)?.toInt(),
      rankedCurrentEmblemUrl: (ranked['currentEmblemUrl'] as String?) ?? '',
      rankedHighestEmblemUrl: (ranked['highestEmblemUrl'] as String?) ?? '',
      fameTier: (fame['tier'] as String?) ?? '',
      famePoints: (fame['points'] as num?)?.toInt() ?? 0,
      fameEmblemUrl: (fame['emblemUrl'] as String?) ?? '',
      prestigeCount: (prestige['count'] as num?)?.toInt() ?? 0,
      prestigeEmblemUrl: (prestige['emblemUrl'] as String?) ?? '',
      battleCard: BattleCardModel.fromJson(battleCard),
      totalBrawlersInGame: (json['totalBrawlersInGame'] as num?)?.toInt() ?? 0,
      ownedBrawlersCount: (json['ownedBrawlersCount'] as num?)?.toInt() ?? 0,
      power11Count: (json['power11Count'] as num?)?.toInt() ?? 0,
      hyperchargeCount: (json['hyperchargeCount'] as num?)?.toInt() ?? 0,
      maxWinStreak: (json['maxWinStreak'] as num?)?.toInt() ?? 0,
      brawlers: ((json['brawlers'] as List?) ?? const [])
          .map((e) => BrawlerModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      progressEvents: ((json['progressEvents'] as List?) ?? const [])
          .map((e) => ProgressAlertEventModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      fetchedAt: (json['fetchedAt'] as String?) ?? DateTime.now().toIso8601String(),
      isDemo: (json['isDemo'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'tag': tag,
        'name': name,
        'nameColor': nameColor,
        'iconUrl': iconUrl,
        'trophies': trophies,
        'highestTrophies': highestTrophies,
        'threeVsThreeVictories': threeVsThreeVictories,
        'soloVictories': soloVictories,
        'duoVictories': duoVictories,
        if (club != null) 'club': club!.toJson(),
        if (rankedCurrentTier.isNotEmpty)
          'ranked': {
            'currentTier': rankedCurrentTier,
            'currentElo': rankedCurrentElo,
            if (rankedCurrentRankId != null) 'currentRankId': rankedCurrentRankId,
            'highestTier': rankedHighestTier,
            'highestElo': rankedHighestElo,
            if (rankedHighestRankId != null) 'highestRankId': rankedHighestRankId,
            'currentEmblemUrl': rankedCurrentEmblemUrl,
            'highestEmblemUrl': rankedHighestEmblemUrl,
          },
        if (fameTier.isNotEmpty)
          'fame': {'tier': fameTier, 'points': famePoints, 'emblemUrl': fameEmblemUrl},
        if (prestigeCount > 0)
          'prestige': {'count': prestigeCount, 'emblemUrl': prestigeEmblemUrl},
        'battleCard': battleCard.toJson(),
        'totalBrawlersInGame': totalBrawlersInGame,
        'ownedBrawlersCount': ownedBrawlersCount,
        'power11Count': power11Count,
        'hyperchargeCount': hyperchargeCount,
        'maxWinStreak': maxWinStreak,
        'brawlers': brawlers.map((e) => e.toJson()).toList(),
        'fetchedAt': fetchedAt,
        'isDemo': isDemo,
      };
}

class SeasonRewardModel {
  const SeasonRewardModel({
    required this.id,
    required this.titleFa,
    required this.titleEn,
    required this.amount,
    required this.iconUrl,
    required this.accentHex,
  });

  final String id;
  final String titleFa;
  final String titleEn;
  final String amount;
  final String iconUrl;
  final String accentHex;

  factory SeasonRewardModel.fromJson(Map<String, dynamic> json) =>
      SeasonRewardModel(
        id: (json['id'] as String?) ?? '',
        titleFa: (json['titleFa'] as String?) ?? '',
        titleEn: (json['titleEn'] as String?) ?? '',
        amount: (json['amount'] as String?) ?? '',
        iconUrl: (json['iconUrl'] as String?) ?? '',
        accentHex: (json['accentHex'] as String?) ?? '#00E5FF',
      );
}

class SeasonShowcaseBrawler {
  const SeasonShowcaseBrawler({
    required this.id,
    required this.name,
    required this.rarityName,
    required this.rarityColor,
    required this.className,
    required this.status,
    required this.releaseLabelFa,
    required this.releaseLabelEn,
    required this.summaryFa,
    required this.summaryEn,
    required this.portraitUrl,
    required this.modelUrl,
    this.creditCost,
    this.boxImageUrl,
  });

  final int id;
  final String name;
  final String rarityName;
  final String rarityColor;
  final String className;
  final String status;
  final String releaseLabelFa;
  final String releaseLabelEn;
  final String summaryFa;
  final String summaryEn;
  final String portraitUrl;
  final String modelUrl;
  final int? creditCost;
  final String? boxImageUrl;

  factory SeasonShowcaseBrawler.fromJson(Map<String, dynamic> json) =>
      SeasonShowcaseBrawler(
        id: (json['id'] as num?)?.toInt() ?? 16000110,
        name: (json['name'] as String?) ?? '',
        rarityName: (json['rarityName'] as String?) ?? 'Mythic',
        rarityColor: (json['rarityColor'] as String?) ?? '#FE5E72',
        className: (json['className'] as String?) ?? 'Damage Dealer',
        status: (json['status'] as String?) ?? 'new',
        releaseLabelFa: (json['releaseLabelFa'] as String?) ?? 'جدید',
        releaseLabelEn: (json['releaseLabelEn'] as String?) ?? 'NEW',
        summaryFa: (json['summaryFa'] as String?) ?? '',
        summaryEn: (json['summaryEn'] as String?) ?? '',
        portraitUrl: (json['portraitUrl'] as String?) ?? '',
        modelUrl: (json['modelUrl'] as String?) ?? '',
        creditCost: (json['creditCost'] as num?)?.toInt(),
        boxImageUrl: json['boxImageUrl'] as String?,
      );
}

class SeasonModel {
  const SeasonModel({
    required this.seasonNumber,
    required this.themeNameEn,
    required this.themeNameFa,
    required this.bannerUrl,
    required this.endsAtUtc,
    required this.autoCollectNoteFa,
    required this.autoCollectNoteEn,
    required this.rewards,
    required this.brawlersShowcase,
  });

  final int seasonNumber;
  final String themeNameEn;
  final String themeNameFa;
  final String bannerUrl;
  final DateTime endsAtUtc;
  final String autoCollectNoteFa;
  final String autoCollectNoteEn;
  final List<SeasonRewardModel> rewards;
  final List<SeasonShowcaseBrawler> brawlersShowcase;

  factory SeasonModel.fromJson(Map<String, dynamic> json) => SeasonModel(
        seasonNumber: (json['seasonNumber'] as num?)?.toInt() ?? 57,
        themeNameEn: (json['themeNameEn'] as String?) ?? 'Brawlidays 2026',
        themeNameFa: (json['themeNameFa'] as String?) ?? 'برالیدیز ۲۰۲۶',
        bannerUrl: (json['bannerUrl'] as String?) ??
            'https://cdn.brawlify.com/brawlers/portraits/16000110.png',
        endsAtUtc: DateTime.tryParse((json['endsAtUtc'] as String?) ?? '') ??
            DateTime.utc(2027, 1, 7, 8, 0),
        autoCollectNoteFa: (json['autoCollectNoteFa'] as String?) ?? '',
        autoCollectNoteEn: (json['autoCollectNoteEn'] as String?) ?? '',
        rewards: ((json['rewards'] as List?) ?? const [])
            .map((e) =>
                SeasonRewardModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        brawlersShowcase: ((json['brawlersShowcase'] as List?) ?? const [])
            .map((e) => SeasonShowcaseBrawler.fromJson(
                Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

class ActiveEventMetaBrawler {
  const ActiveEventMetaBrawler({
    required this.id,
    required this.name,
    required this.portraitUrl,
    required this.winRate,
  });

  final int id;
  final String name;
  final String portraitUrl;
  final double winRate;

  factory ActiveEventMetaBrawler.fromJson(Map<String, dynamic> json) =>
      ActiveEventMetaBrawler(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: (json['name'] as String?) ?? '',
        portraitUrl: (json['portraitUrl'] as String?) ?? '',
        winRate: (json['winRate'] as num?)?.toDouble() ?? 52.0,
      );
}

class ActiveEventModel {
  const ActiveEventModel({
    required this.slotId,
    this.mapId = 0,
    required this.modeName,
    required this.modeColor,
    required this.modeIconUrl,
    required this.mapName,
    required this.mapImageUrl,
    required this.endTime,
    required this.topMetaBrawlers,
  });

  final int slotId;
  final int mapId;
  final String modeName;
  final String modeColor;
  final String modeIconUrl;
  final String mapName;
  final String mapImageUrl;
  final DateTime endTime;
  final List<ActiveEventMetaBrawler> topMetaBrawlers;

  int get effectiveMapId => mapId > 0 ? mapId : slotId;

  factory ActiveEventModel.fromJson(Map<String, dynamic> json) =>
      ActiveEventModel(
        slotId: (json['slotId'] as num?)?.toInt() ?? 0,
        mapId: (json['mapId'] as num?)?.toInt() ?? 0,
        modeName: (json['modeName'] as String?) ?? 'Gem Grab',
        modeColor: (json['modeColor'] as String?) ?? '#D850FF',
        modeIconUrl: (json['modeIconUrl'] as String?) ?? '',
        mapName: (json['mapName'] as String?) ?? 'Hard Rock Mine',
        mapImageUrl: (json['mapImageUrl'] as String?) ?? '',
        endTime: DateTime.tryParse((json['endTime'] as String?) ?? '') ??
            DateTime.now().add(const Duration(hours: 8)),
        topMetaBrawlers: ((json['topMetaBrawlers'] as List?) ?? const [])
            .map((e) => ActiveEventMetaBrawler.fromJson(
                Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

class BrawlerInlineRefModel {
  const BrawlerInlineRefModel({
    required this.id,
    required this.name,
    required this.power,
    required this.portraitUrl,
    this.trophies = 0,
  });

  final int id;
  final String name;
  final int power;
  final int trophies;
  final String portraitUrl;

  factory BrawlerInlineRefModel.fromJson(Map<String, dynamic> json) =>
      BrawlerInlineRefModel(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: (json['name'] as String?) ?? '',
        power: (json['power'] as num?)?.toInt() ?? 11,
        trophies: (json['trophies'] as num?)?.toInt() ?? 0,
        portraitUrl: (json['portraitUrl'] as String?) ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'power': power,
        'trophies': trophies,
        'portraitUrl': portraitUrl,
      };
}

class ToolEventModel {
  const ToolEventModel({
    required this.tool,
    required this.status,
    required this.labelFa,
    required this.labelEn,
    required this.summary,
  });

  final String tool;
  final String status;
  final String labelFa;
  final String labelEn;
  final String summary;

  factory ToolEventModel.fromJson(Map<String, dynamic> json) => ToolEventModel(
        tool: (json['tool'] as String?) ?? '',
        status: (json['status'] as String?) ?? 'completed',
        labelFa: (json['labelFa'] as String?) ?? '',
        labelEn: (json['labelEn'] as String?) ?? '',
        summary: (json['summary'] as String?) ?? '',
      );

  Map<String, dynamic> toJson() => {
        'tool': tool,
        'status': status,
        'labelFa': labelFa,
        'labelEn': labelEn,
        'summary': summary,
      };
}

class BattlePlayerModel {
  const BattlePlayerModel({
    required this.tag,
    required this.name,
    required this.brawlerId,
    required this.brawlerName,
    required this.brawlerPower,
    required this.brawlerTrophies,
  });

  final String tag;
  final String name;
  final int brawlerId;
  final String brawlerName;
  final int brawlerPower;
  final int brawlerTrophies;

  factory BattlePlayerModel.fromJson(Map<String, dynamic> json) =>
      BattlePlayerModel(
        tag: (json['tag'] as String?) ?? '',
        name: (json['name'] as String?) ?? '',
        brawlerId: (json['brawlerId'] as num?)?.toInt() ?? 0,
        brawlerName: (json['brawlerName'] as String?) ?? '',
        brawlerPower: (json['brawlerPower'] as num?)?.toInt() ?? 1,
        brawlerTrophies: (json['brawlerTrophies'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'tag': tag,
        'name': name,
        'brawlerId': brawlerId,
        'brawlerName': brawlerName,
        'brawlerPower': brawlerPower,
        'brawlerTrophies': brawlerTrophies,
      };
}

class BattleLogEntryModel {
  const BattleLogEntryModel({
    required this.battleTime,
    required this.mode,
    required this.mapName,
    required this.battleType,
    required this.result,
    required this.trophyChange,
    required this.durationSeconds,
    required this.userBrawlerId,
    required this.userBrawlerName,
    this.rank,
    this.starPlayerTag,
    this.enemyBrawlers = const [],
    this.teammateBrawlers = const [],
  });

  final String battleTime;
  final String mode;
  final String mapName;
  final String battleType;
  final String result;
  final int? rank;
  final int trophyChange;
  final int durationSeconds;
  final String? starPlayerTag;
  final int userBrawlerId;
  final String userBrawlerName;
  final List<BattlePlayerModel> enemyBrawlers;
  final List<BattlePlayerModel> teammateBrawlers;

  factory BattleLogEntryModel.fromJson(Map<String, dynamic> json) =>
      BattleLogEntryModel(
        battleTime: (json['battleTime'] as String?) ?? '',
        mode: (json['mode'] as String?) ?? 'unknown',
        mapName: (json['mapName'] as String?) ?? 'Unknown',
        battleType: (json['battleType'] as String?) ?? 'ranked',
        result: (json['result'] as String?) ?? 'defeat',
        rank: (json['rank'] as num?)?.toInt(),
        trophyChange: (json['trophyChange'] as num?)?.toInt() ?? 0,
        durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 120,
        starPlayerTag: json['starPlayerTag'] as String?,
        userBrawlerId: (json['userBrawlerId'] as num?)?.toInt() ?? 0,
        userBrawlerName: (json['userBrawlerName'] as String?) ?? '',
        enemyBrawlers: ((json['enemyBrawlers'] as List?) ?? const [])
            .map((e) => BattlePlayerModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        teammateBrawlers: ((json['teammateBrawlers'] as List?) ?? const [])
            .map((e) => BattlePlayerModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'battleTime': battleTime,
        'mode': mode,
        'mapName': mapName,
        'battleType': battleType,
        'result': result,
        if (rank != null) 'rank': rank,
        'trophyChange': trophyChange,
        'durationSeconds': durationSeconds,
        if (starPlayerTag != null) 'starPlayerTag': starPlayerTag,
        'userBrawlerId': userBrawlerId,
        'userBrawlerName': userBrawlerName,
        'enemyBrawlers': enemyBrawlers.map((e) => e.toJson()).toList(),
        'teammateBrawlers': teammateBrawlers.map((e) => e.toJson()).toList(),
      };
}

/// Interactive Generative UI widget payload emitted inside StarrIQ chat bubbles.
sealed class ChatWidgetModel {
  const ChatWidgetModel();

  Map<String, dynamic> toJson();

  static ChatWidgetModel? tryParse(Map<String, dynamic> json) {
    final type = json['type'] as String?;
    try {
      switch (type) {
        case 'brawler_card':
          final buildRaw = json['recommendedBuild'];
          final build = buildRaw is Map ? Map<String, dynamic>.from(buildRaw) : <String, dynamic>{};
          return BrawlerCardChatWidget(
            brawlerId: (json['brawlerId'] as num?)?.toInt() ?? 0,
            name: (json['name'] as String?) ?? '',
            portraitUrl: (json['portraitUrl'] as String?) ?? '',
            power: (json['power'] as num?)?.toInt() ?? 1,
            trophies: (json['trophies'] as num?)?.toInt() ?? 0,
            highestTrophies: (json['highestTrophies'] as num?)?.toInt() ?? 0,
            priorityBadge: (json['priorityBadge'] as String?) ?? '',
            starPower: (build['starPower'] as String?) ?? '-',
            gadget: (build['gadget'] as String?) ?? '-',
            gears: ((build['gears'] as List?) ?? const []).map((e) => e.toString()).toList(),
            reason: (json['reason'] as String?) ?? '',
          );
        case 'brawler_compare':
          final leftRaw = Map<String, dynamic>.from((json['left'] as Map?) ?? {});
          final rightRaw = Map<String, dynamic>.from((json['right'] as Map?) ?? {});
          return BrawlerCompareChatWidget(
            leftName: (leftRaw['name'] as String?) ?? '',
            leftPortraitUrl: (leftRaw['portraitUrl'] as String?) ?? '',
            leftPower: (leftRaw['power'] as num?)?.toInt() ?? 1,
            leftTrophies: (leftRaw['trophies'] as num?)?.toInt() ?? 0,
            leftTier: (leftRaw['metaTier'] as String?) ?? 'A',
            rightName: (rightRaw['name'] as String?) ?? '',
            rightPortraitUrl: (rightRaw['portraitUrl'] as String?) ?? '',
            rightPower: (rightRaw['power'] as num?)?.toInt() ?? 1,
            rightTrophies: (rightRaw['trophies'] as num?)?.toInt() ?? 0,
            rightTier: (rightRaw['metaTier'] as String?) ?? 'A',
            winnerName: (json['winnerName'] as String?) ?? '',
            recommendation: (json['recommendation'] as String?) ?? '',
          );
        case 'map_draft_card':
          final team = ((json['recommendedTeam'] as List?) ?? const [])
              .map((e) {
                final m = Map<String, dynamic>.from(e as Map);
                return MapDraftMember(
                  brawlerId: (m['brawlerId'] as num?)?.toInt() ?? 0,
                  name: (m['name'] as String?) ?? '',
                  portraitUrl: (m['portraitUrl'] as String?) ?? '',
                  ownedP11: (m['ownedP11'] as bool?) ?? false,
                  userPower: (m['userPower'] as num?)?.toInt() ?? 0,
                );
              })
              .toList();
          return MapDraftChatWidget(
            mapName: (json['mapName'] as String?) ?? '',
            mapImageUrl: (json['mapImageUrl'] as String?) ?? '',
            modeName: (json['modeName'] as String?) ?? '',
            modeIconUrl: (json['modeIconUrl'] as String?) ?? '',
            team: team,
            tacticalCallout: (json['tacticalCallout'] as String?) ?? '',
          );
        case 'battle_stats_card':
          return BattleStatsChatWidget(
            matchesAnalyzed: (json['matchesAnalyzed'] as num?)?.toInt() ?? 0,
            recentResults: ((json['recentResults'] as List?) ?? const [])
                .map((e) => e.toString())
                .toList(),
            winRate: (json['winRate'] as num?)?.toDouble() ?? 0,
            currentStreak: (json['currentStreak'] as num?)?.toInt() ?? 0,
            tiltStatus: (json['tiltStatus'] as String?) ?? 'STABLE',
            netTrophyDelta: (json['netTrophyDelta'] as num?)?.toInt() ?? 0,
            nemesisName: json['nemesisName'] as String?,
            nemesisPortraitUrl: json['nemesisPortraitUrl'] as String?,
          );
        case 'roadmap_card':
          final steps = ((json['steps'] as List?) ?? const [])
              .map((e) {
                final s = Map<String, dynamic>.from(e as Map);
                return RoadmapStepItem(
                  title: (s['title'] as String?) ?? '',
                  target: (s['target'] as String?) ?? '',
                  detail: (s['detail'] as String?) ?? '',
                );
              })
              .toList();
          return RoadmapChatWidget(
            headline: (json['headline'] as String?) ?? '',
            steps: steps,
          );
        case 'draft_card':
          final counters = ((json['counters'] as List?) ?? const [])
              .map((e) {
                final c = Map<String, dynamic>.from(e as Map);
                return DraftCounterItem(
                  brawlerId: (c['brawlerId'] as num?)?.toInt() ?? 0,
                  name: (c['name'] as String?) ?? '',
                  portraitUrl: (c['portraitUrl'] as String?) ?? '',
                  power: (c['power'] as num?)?.toInt() ?? 1,
                  hasHypercharge: (c['hasHypercharge'] as bool?) ?? false,
                  reason: (c['reason'] as String?) ?? '',
                );
              })
              .toList();
          final trapRaw = Map<String, dynamic>.from((json['trapWarning'] as Map?) ?? {});
          return DraftChatWidget(
            mapName: (json['mapName'] as String?) ?? '',
            enemies: ((json['enemies'] as List?) ?? const []).map((e) => e.toString()).toList(),
            counters: counters,
            trapName: (trapRaw['name'] as String?) ?? '',
            trapReason: (trapRaw['reason'] as String?) ?? '',
          );
        case 'daily_grind_card':
          final pt = Map<String, dynamic>.from((json['primaryTarget'] as Map?) ?? {});
          final bm = Map<String, dynamic>.from((json['bestLiveMap'] as Map?) ?? {});
          final am = Map<String, dynamic>.from((json['avoidMode'] as Map?) ?? {});
          return DailyGrindChatWidget(
            targetName: (pt['name'] as String?) ?? '',
            targetBrawlerId: (pt['brawlerId'] as num?)?.toInt() ?? 0,
            targetPortraitUrl: (pt['portraitUrl'] as String?) ?? '',
            winsNeeded: (pt['winsNeeded'] as num?)?.toInt() ?? 1,
            targetNote: (pt['note'] as String?) ?? '',
            bestMapName: (bm['mapName'] as String?) ?? '',
            bestModeName: (bm['modeName'] as String?) ?? '',
            bestMapReason: (bm['reason'] as String?) ?? '',
            avoidModeName: (am['modeName'] as String?) ?? '',
            avoidModeReason: (am['reason'] as String?) ?? '',
          );
        case 'daily_recap_card':
          return DailyRecapChatWidget(
            trophyDelta24h: (json['trophyDelta24h'] as num?)?.toInt() ?? 0,
            matches24h: (json['matches24h'] as num?)?.toInt() ?? 0,
            wins24h: (json['wins24h'] as num?)?.toInt() ?? 0,
            losses24h: (json['losses24h'] as num?)?.toInt() ?? 0,
            winRate24h: (json['winRate24h'] as num?)?.toDouble() ?? 0,
            starPlayerCount: (json['starPlayerCount'] as num?)?.toInt() ?? 0,
            bestMap: (json['bestMap'] as String?) ?? '',
            peakHourLabel: (json['peakHourLabel'] as String?) ?? '',
            verdict: (json['verdict'] as String?) ?? '',
          );
        case 'shop_verdict_card':
          return ShopVerdictChatWidget(
            priceGems: (json['priceGems'] as num?)?.toDouble() ?? 0,
            estimatedGemValue: (json['estimatedGemValue'] as num?)?.toDouble() ?? 0,
            multiplier: (json['multiplier'] as num?)?.toDouble() ?? 0,
            verdictCode: (json['verdictCode'] as String?) ?? 'TRAP_SKIP',
            verdictLabel: (json['verdictLabel'] as String?) ?? '',
            itemsSummary: ((json['itemsSummary'] as List?) ?? const [])
                .map((e) => e.toString())
                .toList(),
          );
        case 'battlelog_roast_card':
          return BattlelogRoastChatWidget(
            winRate: (json['winRate'] as num?)?.toDouble() ?? 0,
            streak: (json['streak'] as num?)?.toInt() ?? 0,
            avgPowerDiff: (json['avgPowerDiff'] as num?)?.toDouble() ?? 0,
            avgTrophyDiff: (json['avgTrophyDiff'] as num?)?.toDouble() ?? 0,
            starPlayerRate: (json['starPlayerRate'] as num?)?.toDouble() ?? 0,
            peakWindow: (json['peakWindow'] as String?) ?? '',
            bleedingMode: (json['bleedingMode'] as String?) ?? '',
            roastLine: (json['roastLine'] as String?) ?? '',
          );
        case 'state_mutation_card':
          final muts = ((json['mutations'] as List?) ?? const [])
              .map((e) {
                final m = Map<String, dynamic>.from(e as Map);
                return StateMutationItem(
                  domain: (m['domain'] as String?) ?? 'resources',
                  key: (m['key'] as String?) ?? '',
                  value: m['value'] ?? '',
                  label: (m['label'] as String?) ?? '',
                );
              })
              .toList();
          return StateMutationChatWidget(
            title: (json['title'] as String?) ?? '',
            mutations: muts,
          );
        default:
          return null;
      }
    } catch (_) {
      return null;
    }
  }
}

class RoadmapStepItem {
  const RoadmapStepItem({
    required this.title,
    required this.target,
    required this.detail,
  });

  final String title;
  final String target;
  final String detail;

  Map<String, dynamic> toJson() => {
        'title': title,
        'target': target,
        'detail': detail,
      };
}

class RoadmapChatWidget extends ChatWidgetModel {
  const RoadmapChatWidget({
    required this.headline,
    required this.steps,
  });

  final String headline;
  final List<RoadmapStepItem> steps;

  @override
  Map<String, dynamic> toJson() => {
        'type': 'roadmap_card',
        'headline': headline,
        'steps': steps.map((s) => s.toJson()).toList(),
      };
}

class BrawlerCardChatWidget extends ChatWidgetModel {
  const BrawlerCardChatWidget({
    required this.brawlerId,
    required this.name,
    required this.portraitUrl,
    required this.power,
    required this.trophies,
    required this.highestTrophies,
    required this.priorityBadge,
    required this.starPower,
    required this.gadget,
    required this.gears,
    required this.reason,
  });

  final int brawlerId;
  final String name;
  final String portraitUrl;
  final int power;
  final int trophies;
  final int highestTrophies;
  final String priorityBadge;
  final String starPower;
  final String gadget;
  final List<String> gears;
  final String reason;

  @override
  Map<String, dynamic> toJson() => {
        'type': 'brawler_card',
        'brawlerId': brawlerId,
        'name': name,
        'portraitUrl': portraitUrl,
        'power': power,
        'trophies': trophies,
        'highestTrophies': highestTrophies,
        'priorityBadge': priorityBadge,
        'recommendedBuild': {
          'starPower': starPower,
          'gadget': gadget,
          'gears': gears,
        },
        'reason': reason,
      };
}

class BrawlerCompareChatWidget extends ChatWidgetModel {
  const BrawlerCompareChatWidget({
    required this.leftName,
    required this.leftPortraitUrl,
    required this.leftPower,
    required this.leftTrophies,
    required this.leftTier,
    required this.rightName,
    required this.rightPortraitUrl,
    required this.rightPower,
    required this.rightTrophies,
    required this.rightTier,
    required this.winnerName,
    required this.recommendation,
  });

  final String leftName;
  final String leftPortraitUrl;
  final int leftPower;
  final int leftTrophies;
  final String leftTier;
  final String rightName;
  final String rightPortraitUrl;
  final int rightPower;
  final int rightTrophies;
  final String rightTier;
  final String winnerName;
  final String recommendation;

  @override
  Map<String, dynamic> toJson() => {
        'type': 'brawler_compare',
        'left': {
          'name': leftName,
          'portraitUrl': leftPortraitUrl,
          'power': leftPower,
          'trophies': leftTrophies,
          'metaTier': leftTier,
        },
        'right': {
          'name': rightName,
          'portraitUrl': rightPortraitUrl,
          'power': rightPower,
          'trophies': rightTrophies,
          'metaTier': rightTier,
        },
        'winnerName': winnerName,
        'recommendation': recommendation,
      };
}

class MapDraftMember {
  const MapDraftMember({
    required this.brawlerId,
    required this.name,
    required this.portraitUrl,
    required this.ownedP11,
    required this.userPower,
  });

  final int brawlerId;
  final String name;
  final String portraitUrl;
  final bool ownedP11;
  final int userPower;

  Map<String, dynamic> toJson() => {
        'brawlerId': brawlerId,
        'name': name,
        'portraitUrl': portraitUrl,
        'ownedP11': ownedP11,
        'userPower': userPower,
      };
}

class MapDraftChatWidget extends ChatWidgetModel {
  const MapDraftChatWidget({
    required this.mapName,
    required this.mapImageUrl,
    required this.modeName,
    required this.modeIconUrl,
    required this.team,
    required this.tacticalCallout,
  });

  final String mapName;
  final String mapImageUrl;
  final String modeName;
  final String modeIconUrl;
  final List<MapDraftMember> team;
  final String tacticalCallout;

  @override
  Map<String, dynamic> toJson() => {
        'type': 'map_draft_card',
        'mapName': mapName,
        'mapImageUrl': mapImageUrl,
        'modeName': modeName,
        'modeIconUrl': modeIconUrl,
        'recommendedTeam': team.map((m) => m.toJson()).toList(),
        'tacticalCallout': tacticalCallout,
      };
}

class BattleStatsChatWidget extends ChatWidgetModel {
  const BattleStatsChatWidget({
    required this.matchesAnalyzed,
    required this.recentResults,
    required this.winRate,
    required this.currentStreak,
    required this.tiltStatus,
    required this.netTrophyDelta,
    this.nemesisName,
    this.nemesisPortraitUrl,
  });

  final int matchesAnalyzed;
  final List<String> recentResults;
  final double winRate;
  final int currentStreak;
  final String tiltStatus;
  final int netTrophyDelta;
  final String? nemesisName;
  final String? nemesisPortraitUrl;

  @override
  Map<String, dynamic> toJson() => {
        'type': 'battle_stats_card',
        'matchesAnalyzed': matchesAnalyzed,
        'recentResults': recentResults,
        'winRate': winRate,
        'currentStreak': currentStreak,
        'tiltStatus': tiltStatus,
        'netTrophyDelta': netTrophyDelta,
        if (nemesisName != null) 'nemesisName': nemesisName,
        if (nemesisPortraitUrl != null) 'nemesisPortraitUrl': nemesisPortraitUrl,
      };
}

class DraftCounterItem {
  const DraftCounterItem({
    required this.brawlerId,
    required this.name,
    required this.portraitUrl,
    required this.power,
    required this.hasHypercharge,
    required this.reason,
  });

  final int brawlerId;
  final String name;
  final String portraitUrl;
  final int power;
  final bool hasHypercharge;
  final String reason;

  Map<String, dynamic> toJson() => {
        'brawlerId': brawlerId,
        'name': name,
        'portraitUrl': portraitUrl,
        'power': power,
        'hasHypercharge': hasHypercharge,
        'reason': reason,
      };
}

class DraftChatWidget extends ChatWidgetModel {
  const DraftChatWidget({
    required this.mapName,
    required this.enemies,
    required this.counters,
    required this.trapName,
    required this.trapReason,
  });

  final String mapName;
  final List<String> enemies;
  final List<DraftCounterItem> counters;
  final String trapName;
  final String trapReason;

  @override
  Map<String, dynamic> toJson() => {
        'type': 'draft_card',
        'mapName': mapName,
        'enemies': enemies,
        'counters': counters.map((c) => c.toJson()).toList(),
        'trapWarning': {'name': trapName, 'reason': trapReason},
      };
}

class DailyGrindChatWidget extends ChatWidgetModel {
  const DailyGrindChatWidget({
    required this.targetName,
    required this.targetBrawlerId,
    required this.targetPortraitUrl,
    required this.winsNeeded,
    required this.targetNote,
    required this.bestMapName,
    required this.bestModeName,
    required this.bestMapReason,
    required this.avoidModeName,
    required this.avoidModeReason,
  });

  final String targetName;
  final int targetBrawlerId;
  final String targetPortraitUrl;
  final int winsNeeded;
  final String targetNote;
  final String bestMapName;
  final String bestModeName;
  final String bestMapReason;
  final String avoidModeName;
  final String avoidModeReason;

  @override
  Map<String, dynamic> toJson() => {
        'type': 'daily_grind_card',
        'primaryTarget': {
          'name': targetName,
          'brawlerId': targetBrawlerId,
          'portraitUrl': targetPortraitUrl,
          'winsNeeded': winsNeeded,
          'note': targetNote,
        },
        'bestLiveMap': {
          'mapName': bestMapName,
          'modeName': bestModeName,
          'reason': bestMapReason,
        },
        'avoidMode': {
          'modeName': avoidModeName,
          'reason': avoidModeReason,
        },
      };
}

class DailyRecapChatWidget extends ChatWidgetModel {
  const DailyRecapChatWidget({
    required this.trophyDelta24h,
    required this.matches24h,
    required this.wins24h,
    required this.losses24h,
    required this.winRate24h,
    required this.starPlayerCount,
    required this.bestMap,
    required this.peakHourLabel,
    required this.verdict,
  });

  final int trophyDelta24h;
  final int matches24h;
  final int wins24h;
  final int losses24h;
  final double winRate24h;
  final int starPlayerCount;
  final String bestMap;
  final String peakHourLabel;
  final String verdict;

  @override
  Map<String, dynamic> toJson() => {
        'type': 'daily_recap_card',
        'trophyDelta24h': trophyDelta24h,
        'matches24h': matches24h,
        'wins24h': wins24h,
        'losses24h': losses24h,
        'winRate24h': winRate24h,
        'starPlayerCount': starPlayerCount,
        'bestMap': bestMap,
        'peakHourLabel': peakHourLabel,
        'verdict': verdict,
      };
}

class ShopVerdictChatWidget extends ChatWidgetModel {
  const ShopVerdictChatWidget({
    required this.priceGems,
    required this.estimatedGemValue,
    required this.multiplier,
    required this.verdictCode,
    required this.verdictLabel,
    required this.itemsSummary,
  });

  final double priceGems;
  final double estimatedGemValue;
  final double multiplier;
  final String verdictCode;
  final String verdictLabel;
  final List<String> itemsSummary;

  @override
  Map<String, dynamic> toJson() => {
        'type': 'shop_verdict_card',
        'priceGems': priceGems,
        'estimatedGemValue': estimatedGemValue,
        'multiplier': multiplier,
        'verdictCode': verdictCode,
        'verdictLabel': verdictLabel,
        'itemsSummary': itemsSummary,
      };
}

class BattlelogRoastChatWidget extends ChatWidgetModel {
  const BattlelogRoastChatWidget({
    required this.winRate,
    required this.streak,
    required this.avgPowerDiff,
    required this.avgTrophyDiff,
    required this.starPlayerRate,
    required this.peakWindow,
    required this.bleedingMode,
    required this.roastLine,
  });

  final double winRate;
  final int streak;
  final double avgPowerDiff;
  final double avgTrophyDiff;
  final double starPlayerRate;
  final String peakWindow;
  final String bleedingMode;
  final String roastLine;

  @override
  Map<String, dynamic> toJson() => {
        'type': 'battlelog_roast_card',
        'winRate': winRate,
        'streak': streak,
        'avgPowerDiff': avgPowerDiff,
        'avgTrophyDiff': avgTrophyDiff,
        'starPlayerRate': starPlayerRate,
        'peakWindow': peakWindow,
        'bleedingMode': bleedingMode,
        'roastLine': roastLine,
      };
}

class StateMutationItem {
  const StateMutationItem({
    required this.domain,
    required this.key,
    required this.value,
    required this.label,
  });

  final String domain; // resources | cosmetics | profile | export_toggle | memory | settings
  final String key;
  final dynamic value;
  final String label;

  Map<String, dynamic> toJson() => {
        'domain': domain,
        'key': key,
        'value': value,
        'label': label,
      };
}

class StateMutationChatWidget extends ChatWidgetModel {
  const StateMutationChatWidget({
    required this.title,
    required this.mutations,
    this.applied = false,
  });

  final String title;
  final List<StateMutationItem> mutations;
  final bool applied;

  @override
  Map<String, dynamic> toJson() => {
        'type': 'state_mutation_card',
        'title': title,
        'mutations': mutations.map((m) => m.toJson()).toList(),
        'applied': applied,
      };
}

class ChatMessageModel {
  const ChatMessageModel({
    required this.id,
    required this.role,
    required this.text,
    required this.createdAt,
    this.imageBase64,
    this.thinkingSteps = const [],
    this.toolEvents = const [],
    this.brawlerRefs = const [],
    this.widgets = const [],
    this.isError = false,
  });

  final String id;
  final String role;
  final String text;
  final DateTime createdAt;
  final String? imageBase64;
  final List<String> thinkingSteps;
  final List<ToolEventModel> toolEvents;
  final List<BrawlerInlineRefModel> brawlerRefs;
  final List<ChatWidgetModel> widgets;
  final bool isError;

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) =>
      ChatMessageModel(
        id: (json['id'] as String?) ?? '',
        role: (json['role'] as String?) ?? 'assistant',
        text: (json['text'] as String?) ?? '',
        createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
            DateTime.now(),
        thinkingSteps: ((json['thinkingSteps'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        toolEvents: ((json['toolEvents'] as List?) ?? const [])
            .map((e) => ToolEventModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        brawlerRefs: ((json['brawlerRefs'] as List?) ?? const [])
            .map((e) =>
                BrawlerInlineRefModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        widgets: ((json['widgets'] as List?) ?? const [])
            .map((e) =>
                e is Map ? ChatWidgetModel.tryParse(Map<String, dynamic>.from(e)) : null)
            .whereType<ChatWidgetModel>()
            .toList(),
        isError: (json['isError'] as bool?) ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'role': role,
        'text': text,
        'createdAt': createdAt.toIso8601String(),
        'thinkingSteps': thinkingSteps,
        'toolEvents': toolEvents.map((e) => e.toJson()).toList(),
        'brawlerRefs': brawlerRefs.map((e) => e.toJson()).toList(),
        'widgets': widgets.map((e) => e.toJson()).toList(),
        'isError': isError,
      };
}

class ChatThreadModel {
  const ChatThreadModel({
    required this.id,
    required this.title,
    required this.updatedAt,
    required this.messages,
  });

  final String id;
  final String title;
  final DateTime updatedAt;
  final List<ChatMessageModel> messages;

  factory ChatThreadModel.fromJson(Map<String, dynamic> json) =>
      ChatThreadModel(
        id: (json['id'] as String?) ?? '',
        title: (json['title'] as String?) ?? 'Chat',
        updatedAt: DateTime.tryParse((json['updatedAt'] as String?) ?? '') ??
            DateTime.now(),
        messages: ((json['messages'] as List?) ?? const [])
            .map((e) =>
                ChatMessageModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'updatedAt': updatedAt.toIso8601String(),
        'messages': messages.map((m) => m.toJson()).toList(),
      };
}

class PersonalMemoryModel {
  const PersonalMemoryModel({
    this.pushGoal = '',
    this.preferredModes = const [],
    this.favoriteBrawlers = const [],
    this.dislikedBrawlers = const [],
    this.notes = '',
    this.aiTone = 'bro',
  });

  final String pushGoal;
  final List<String> preferredModes;
  final List<String> favoriteBrawlers;
  final List<String> dislikedBrawlers;
  final String notes;
  final String aiTone; // 'bro' | 'balanced' | 'concise'

  static const PersonalMemoryModel empty = PersonalMemoryModel();

  bool get hasContent =>
      pushGoal.trim().isNotEmpty ||
      preferredModes.isNotEmpty ||
      favoriteBrawlers.isNotEmpty ||
      dislikedBrawlers.isNotEmpty ||
      notes.trim().isNotEmpty ||
      aiTone != 'bro';

  PersonalMemoryModel copyWith({
    String? pushGoal,
    List<String>? preferredModes,
    List<String>? favoriteBrawlers,
    List<String>? dislikedBrawlers,
    String? notes,
    String? aiTone,
  }) =>
      PersonalMemoryModel(
        pushGoal: pushGoal ?? this.pushGoal,
        preferredModes: preferredModes ?? this.preferredModes,
        favoriteBrawlers: favoriteBrawlers ?? this.favoriteBrawlers,
        dislikedBrawlers: dislikedBrawlers ?? this.dislikedBrawlers,
        notes: notes ?? this.notes,
        aiTone: aiTone ?? this.aiTone,
      );

  factory PersonalMemoryModel.fromJson(Map<String, dynamic> json) =>
      PersonalMemoryModel(
        pushGoal: (json['pushGoal'] as String?) ?? '',
        preferredModes: ((json['preferredModes'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        favoriteBrawlers: ((json['favoriteBrawlers'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        dislikedBrawlers: ((json['dislikedBrawlers'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        notes: (json['notes'] as String?) ?? '',
        aiTone: (json['aiTone'] as String?) ?? 'bro',
      );

  Map<String, dynamic> toJson() => {
        'pushGoal': pushGoal,
        'preferredModes': preferredModes,
        'favoriteBrawlers': favoriteBrawlers,
        'dislikedBrawlers': dislikedBrawlers,
        'notes': notes,
        'aiTone': aiTone,
      };
}

class NewsArticleModel {
  const NewsArticleModel({
    required this.id,
    required this.title,
    required this.titleFa,
    required this.summary,
    required this.summaryFa,
    required this.category,
    required this.badgeFa,
    required this.badgeEn,
    required this.sourceName,
    required this.url,
    required this.imageUrl,
    required this.publishedAt,
  });

  final String id;
  final String title;
  final String titleFa;
  final String summary;
  final String summaryFa;
  final String category; // official | balance | early_access | rumor
  final String badgeFa;
  final String badgeEn;
  final String sourceName;
  final String url;
  final String imageUrl;
  final String publishedAt;

  factory NewsArticleModel.fromJson(Map<String, dynamic> json) =>
      NewsArticleModel(
        id: (json['id'] as String?) ?? '',
        title: (json['title'] as String?) ?? '',
        titleFa: (json['titleFa'] as String?) ?? '',
        summary: (json['summary'] as String?) ?? '',
        summaryFa: (json['summaryFa'] as String?) ?? '',
        category: (json['category'] as String?) ?? 'official',
        badgeFa: (json['badgeFa'] as String?) ?? 'رسمی',
        badgeEn: (json['badgeEn'] as String?) ?? 'Official',
        sourceName: (json['sourceName'] as String?) ?? 'StarrIQ Dispatch',
        url: (json['url'] as String?) ?? '',
        imageUrl: (json['imageUrl'] as String?) ?? '',
        publishedAt: (json['publishedAt'] as String?) ?? '',
      );
}

class VisionSyncModel {
  const VisionSyncModel({
    this.gems,
    this.coins,
    this.powerPoints,
    this.bling,
    this.rankedTier,
    this.fameTier,
    this.prestigeCount,
    this.battleCardTitle,
    this.confidence = 0.0,
    this.notes = '',
  });

  final int? gems;
  final int? coins;
  final int? powerPoints;
  final int? bling;
  final String? rankedTier;
  final String? fameTier;
  final int? prestigeCount;
  final String? battleCardTitle;
  final double confidence;
  final String notes;

  factory VisionSyncModel.fromJson(Map<String, dynamic> json) =>
      VisionSyncModel(
        gems: (json['gems'] as num?)?.toInt(),
        coins: (json['coins'] as num?)?.toInt(),
        powerPoints: (json['powerPoints'] as num?)?.toInt(),
        bling: (json['bling'] as num?)?.toInt(),
        rankedTier: json['rankedTier'] as String?,
        fameTier: json['fameTier'] as String?,
        prestigeCount: (json['prestigeCount'] as num?)?.toInt(),
        battleCardTitle: json['battleCardTitle'] as String?,
        confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
        notes: (json['notes'] as String?) ?? '',
      );
}

class BattlePsychologyModel {
  const BattlePsychologyModel({
    required this.matchesAnalyzed,
    required this.recentWinRate,
    required this.currentStreak,
    required this.tiltRiskScore,
    required this.tiltStatus,
    required this.starPlayerRate,
    required this.clutchWinRate,
    required this.netTrophiesRecent,
  });

  final int matchesAnalyzed;
  final double recentWinRate;
  final int currentStreak;
  final double tiltRiskScore;
  final String tiltStatus;
  final double starPlayerRate;
  final double clutchWinRate;
  final int netTrophiesRecent;

  factory BattlePsychologyModel.fromJson(Map<String, dynamic> json) =>
      BattlePsychologyModel(
        matchesAnalyzed: (json['matchesAnalyzed'] as num?)?.toInt() ?? 0,
        recentWinRate: (json['recentWinRate'] as num?)?.toDouble() ?? 54.0,
        currentStreak: (json['currentStreak'] as num?)?.toInt() ?? 0,
        tiltRiskScore: (json['tiltRiskScore'] as num?)?.toDouble() ?? 18.0,
        tiltStatus: (json['tiltStatus'] as String?) ?? 'STABLE',
        starPlayerRate: (json['starPlayerRate'] as num?)?.toDouble() ?? 0.0,
        clutchWinRate: (json['clutchWinRate'] as num?)?.toDouble() ?? 0.0,
        netTrophiesRecent: (json['netTrophiesRecent'] as num?)?.toInt() ?? 0,
      );
}

class ModeMasteryModel {
  const ModeMasteryModel({
    required this.mode,
    required this.matches,
    required this.wins,
    required this.winRate,
    required this.ciLow,
    required this.ciHigh,
    required this.strongestBrawler,
    required this.masteryScore,
  });

  final String mode;
  final int matches;
  final int wins;
  final double winRate;
  final double ciLow;
  final double ciHigh;
  final String strongestBrawler;
  final double masteryScore;

  factory ModeMasteryModel.fromJson(Map<String, dynamic> json) =>
      ModeMasteryModel(
        mode: (json['mode'] as String?) ?? 'Gem Grab',
        matches: (json['matches'] as num?)?.toInt() ?? 0,
        wins: (json['wins'] as num?)?.toInt() ?? 0,
        winRate: (json['winRate'] as num?)?.toDouble() ?? 50.0,
        ciLow: (json['ciLow'] as num?)?.toDouble() ?? 35.0,
        ciHigh: (json['ciHigh'] as num?)?.toDouble() ?? 65.0,
        strongestBrawler: (json['strongestBrawler'] as String?) ?? '',
        masteryScore: (json['masteryScore'] as num?)?.toDouble() ?? 50.0,
      );
}

class CounterPickModel {
  const CounterPickModel({
    required this.id,
    required this.name,
    required this.power,
    required this.trophies,
    required this.counterScore,
    required this.portraitUrl,
  });

  final int id;
  final String name;
  final int power;
  final int trophies;
  final double counterScore;
  final String portraitUrl;

  factory CounterPickModel.fromJson(Map<String, dynamic> json) =>
      CounterPickModel(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: (json['name'] as String?) ?? '',
        power: (json['power'] as num?)?.toInt() ?? 11,
        trophies: (json['trophies'] as num?)?.toInt() ?? 0,
        counterScore: (json['counterScore'] as num?)?.toDouble() ?? 75.0,
        portraitUrl: (json['portraitUrl'] as String?) ?? '',
      );
}

class NemesisModel {
  const NemesisModel({
    required this.brawlerId,
    required this.name,
    required this.lossesAgainst,
    required this.encounters,
    required this.lossRate,
    required this.portraitUrl,
    required this.recommendedCounters,
  });

  final int brawlerId;
  final String name;
  final int lossesAgainst;
  final int encounters;
  final double lossRate;
  final String portraitUrl;
  final List<CounterPickModel> recommendedCounters;

  factory NemesisModel.fromJson(Map<String, dynamic> json) => NemesisModel(
        brawlerId: (json['brawlerId'] as num?)?.toInt() ?? 0,
        name: (json['name'] as String?) ?? '',
        lossesAgainst: (json['lossesAgainst'] as num?)?.toInt() ?? 0,
        encounters: (json['encounters'] as num?)?.toInt() ?? 0,
        lossRate: (json['lossRate'] as num?)?.toDouble() ?? 0.0,
        portraitUrl: (json['portraitUrl'] as String?) ?? '',
        recommendedCounters: ((json['recommendedCounters'] as List?) ?? const [])
            .map((e) =>
                CounterPickModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

class EconomyRoiModel {
  const EconomyRoiModel({
    required this.actionId,
    required this.category,
    required this.title,
    required this.costLabel,
    required this.valuePerCoin,
    required this.valuePerGem,
    required this.roiScore,
    required this.recommendation,
  });

  final String actionId;
  final String category;
  final String title;
  final String costLabel;
  final double valuePerCoin;
  final double valuePerGem;
  final double roiScore;
  final String recommendation;

  factory EconomyRoiModel.fromJson(Map<String, dynamic> json) =>
      EconomyRoiModel(
        actionId: (json['actionId'] as String?) ?? '',
        category: (json['category'] as String?) ?? 'upgrade',
        title: (json['title'] as String?) ?? '',
        costLabel: (json['costLabel'] as String?) ?? '',
        valuePerCoin: (json['valuePerCoin'] as num?)?.toDouble() ?? 0.0,
        valuePerGem: (json['valuePerGem'] as num?)?.toDouble() ?? 0.0,
        roiScore: (json['roiScore'] as num?)?.toDouble() ?? 0.0,
        recommendation: (json['recommendation'] as String?) ?? '',
      );
}

class HighVelocityBrawlerModel {
  const HighVelocityBrawlerModel({
    required this.id,
    required this.name,
    required this.power,
    required this.trophies,
    required this.expectedGainPerMatch,
    required this.velocityScore,
    required this.portraitUrl,
  });

  final int id;
  final String name;
  final int power;
  final int trophies;
  final double expectedGainPerMatch;
  final double velocityScore;
  final String portraitUrl;

  factory HighVelocityBrawlerModel.fromJson(Map<String, dynamic> json) =>
      HighVelocityBrawlerModel(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: (json['name'] as String?) ?? '',
        power: (json['power'] as num?)?.toInt() ?? 11,
        trophies: (json['trophies'] as num?)?.toInt() ?? 0,
        expectedGainPerMatch:
            (json['expectedGainPerMatch'] as num?)?.toDouble() ?? 2.5,
        velocityScore: (json['velocityScore'] as num?)?.toDouble() ?? 70.0,
        portraitUrl: (json['portraitUrl'] as String?) ?? '',
      );
}

class TrophyPushForecastModel {
  const TrophyPushForecastModel({
    required this.currentTrophies,
    required this.targetTrophies,
    required this.trophiesRemaining,
    required this.iterations,
    required this.p25Matches,
    required this.p50Matches,
    required this.p75Matches,
    required this.estimatedHoursP50,
    required this.effectiveWinRate,
    required this.runtimeMs,
    required this.topVelocityBrawlers,
  });

  final int currentTrophies;
  final int targetTrophies;
  final int trophiesRemaining;
  final int iterations;
  final int p25Matches;
  final int p50Matches;
  final int p75Matches;
  final double estimatedHoursP50;
  final double effectiveWinRate;
  final double runtimeMs;
  final List<HighVelocityBrawlerModel> topVelocityBrawlers;

  factory TrophyPushForecastModel.fromJson(Map<String, dynamic> json) =>
      TrophyPushForecastModel(
        currentTrophies: (json['currentTrophies'] as num?)?.toInt() ?? 0,
        targetTrophies: (json['targetTrophies'] as num?)?.toInt() ?? 85000,
        trophiesRemaining: (json['trophiesRemaining'] as num?)?.toInt() ?? 0,
        iterations: (json['iterations'] as num?)?.toInt() ?? 1000,
        p25Matches: (json['p25Matches'] as num?)?.toInt() ?? 0,
        p50Matches: (json['p50Matches'] as num?)?.toInt() ?? 0,
        p75Matches: (json['p75Matches'] as num?)?.toInt() ?? 0,
        estimatedHoursP50:
            (json['estimatedHoursP50'] as num?)?.toDouble() ?? 0.0,
        effectiveWinRate:
            (json['effectiveWinRate'] as num?)?.toDouble() ?? 56.0,
        runtimeMs: (json['runtimeMs'] as num?)?.toDouble() ?? 0.0,
        topVelocityBrawlers:
            ((json['topVelocityBrawlers'] as List?) ?? const [])
                .map((e) => HighVelocityBrawlerModel.fromJson(
                    Map<String, dynamic>.from(e as Map)))
                .toList(),
      );
}

class DeepIntelligenceModel {
  const DeepIntelligenceModel({
    required this.engineSource,
    required this.playerTag,
    required this.battlePsychology,
    required this.modeMastery,
    required this.nemesisReport,
    required this.economyRoi,
    required this.pushForecast,
  });

  final String engineSource; // 'tactical_core' | 'edge_fallback'
  final String playerTag;
  final BattlePsychologyModel battlePsychology;
  final List<ModeMasteryModel> modeMastery;
  final List<NemesisModel> nemesisReport;
  final List<EconomyRoiModel> economyRoi;
  final TrophyPushForecastModel? pushForecast;

  factory DeepIntelligenceModel.fromJson(Map<String, dynamic> json) =>
      DeepIntelligenceModel(
        engineSource: (json['engineSource'] as String?) ?? 'worker_fallback',
        playerTag: (json['playerTag'] as String?) ?? '#STARRIQ',
        battlePsychology: BattlePsychologyModel.fromJson(
          Map<String, dynamic>.from((json['battlePsychology'] as Map?) ?? {}),
        ),
        modeMastery: ((json['modeMastery'] as List?) ?? const [])
            .map((e) =>
                ModeMasteryModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        nemesisReport: ((json['nemesisReport'] as List?) ?? const [])
            .map((e) =>
                NemesisModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        economyRoi: ((json['economyRoi'] as List?) ?? const [])
            .map((e) =>
                EconomyRoiModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        pushForecast: json['pushForecast'] != null
            ? TrophyPushForecastModel.fromJson(
                Map<String, dynamic>.from(json['pushForecast'] as Map))
            : null,
      );
}

class ClubMemberSummary {
  const ClubMemberSummary({
    required this.tag,
    required this.name,
    required this.role,
    required this.trophies,
    required this.iconUrl,
  });

  final String tag;
  final String name;
  final String role;
  final int trophies;
  final String iconUrl;

  factory ClubMemberSummary.fromJson(Map<String, dynamic> json) =>
      ClubMemberSummary(
        tag: (json['tag'] as String?) ?? '',
        name: (json['name'] as String?) ?? '',
        role: (json['role'] as String?) ?? 'member',
        trophies: (json['trophies'] as num?)?.toInt() ?? 0,
        iconUrl: (json['iconUrl'] as String?) ?? '',
      );
}

class ClubDetailsModel {
  const ClubDetailsModel({
    required this.tag,
    required this.name,
    required this.description,
    required this.badgeId,
    required this.badgeUrl,
    required this.trophies,
    required this.requiredTrophies,
    required this.type,
    required this.memberCount,
    required this.maxMembers,
    required this.topMembers,
    required this.fetchedAt,
  });

  final String tag;
  final String name;
  final String description;
  final int badgeId;
  final String badgeUrl;
  final int trophies;
  final int requiredTrophies;
  final String type;
  final int memberCount;
  final int maxMembers;
  final List<ClubMemberSummary> topMembers;
  final String fetchedAt;

  factory ClubDetailsModel.fromJson(Map<String, dynamic> json) =>
      ClubDetailsModel(
        tag: (json['tag'] as String?) ?? '',
        name: (json['name'] as String?) ?? '',
        description: (json['description'] as String?) ?? '',
        badgeId: (json['badgeId'] as num?)?.toInt() ?? 8000000,
        badgeUrl: (json['badgeUrl'] as String?) ?? '',
        trophies: (json['trophies'] as num?)?.toInt() ?? 0,
        requiredTrophies: (json['requiredTrophies'] as num?)?.toInt() ?? 0,
        type: (json['type'] as String?) ?? 'open',
        memberCount: (json['memberCount'] as num?)?.toInt() ?? 0,
        maxMembers: (json['maxMembers'] as num?)?.toInt() ?? 30,
        topMembers: ((json['topMembers'] as List?) ?? const [])
            .map((e) =>
                ClubMemberSummary.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        fetchedAt: (json['fetchedAt'] as String?) ?? '',
      );
}

class PrestigeSummaryModel {
  const PrestigeSummaryModel({
    required this.totalPrestigeCount,
    required this.tier1Count,
    required this.tier2Count,
    required this.tier3PlusCount,
  });

  final int totalPrestigeCount;
  final int tier1Count; // Silver-Sapphire (1,000-1,999)
  final int tier2Count; // Imperial Crimson (2,000-2,999)
  final int tier3PlusCount; // Radiant Gold (3,000+, 4+ shares Tier 3 icon)
}

class TimeWindowStatModel {
  const TimeWindowStatModel({
    required this.bucket,
    required this.labelFa,
    required this.labelEn,
    required this.matches,
    required this.wins,
    required this.winRate,
  });

  final String bucket;
  final String labelFa;
  final String labelEn;
  final int matches;
  final int wins;
  final double winRate;

  factory TimeWindowStatModel.fromJson(Map<String, dynamic> json) =>
      TimeWindowStatModel(
        bucket: (json['bucket'] as String?) ?? '',
        labelFa: (json['labelFa'] as String?) ?? '',
        labelEn: (json['labelEn'] as String?) ?? '',
        matches: (json['matches'] as num?)?.toInt() ?? 0,
        wins: (json['wins'] as num?)?.toInt() ?? 0,
        winRate: (json['winRate'] as num?)?.toDouble() ?? 0,
      );
}

class BattleLogForensicsModel {
  const BattleLogForensicsModel({
    required this.matchesAnalyzed,
    required this.wins,
    required this.losses,
    required this.draws,
    required this.winRate,
    required this.netTrophyDelta,
    required this.currentStreak,
    required this.maxLossStreak,
    required this.starPlayerCount,
    required this.starPlayerRate,
    this.topStarPlayerBrawler,
    required this.avgPowerDiff,
    required this.avgTrophyDiff,
    required this.unfairMatchCount,
    this.peakWindow,
    this.tiltWindow,
    this.timeWindows = const [],
    this.bestTeammateName,
    this.bestTeammateWinRate,
    this.premadeWinRate,
    this.soloWinRate,
    this.bleedingMode,
    this.bleedingBrawler,
    required this.tiltRisk,
    this.recentResults = const [],
    required this.summaryLineFa,
    required this.summaryLineEn,
  });

  final int matchesAnalyzed;
  final int wins;
  final int losses;
  final int draws;
  final double winRate;
  final int netTrophyDelta;
  final int currentStreak;
  final int maxLossStreak;
  final int starPlayerCount;
  final double starPlayerRate;
  final String? topStarPlayerBrawler;
  final double avgPowerDiff;
  final double avgTrophyDiff;
  final int unfairMatchCount;
  final TimeWindowStatModel? peakWindow;
  final TimeWindowStatModel? tiltWindow;
  final List<TimeWindowStatModel> timeWindows;
  final String? bestTeammateName;
  final double? bestTeammateWinRate;
  final double? premadeWinRate;
  final double? soloWinRate;
  final String? bleedingMode;
  final String? bleedingBrawler;
  final String tiltRisk;
  final List<String> recentResults;
  final String summaryLineFa;
  final String summaryLineEn;

  factory BattleLogForensicsModel.fromJson(Map<String, dynamic> json) {
    final tm = json['bestTeammate'] is Map
        ? Map<String, dynamic>.from(json['bestTeammate'] as Map)
        : null;
    return BattleLogForensicsModel(
      matchesAnalyzed: (json['matchesAnalyzed'] as num?)?.toInt() ?? 0,
      wins: (json['wins'] as num?)?.toInt() ?? 0,
      losses: (json['losses'] as num?)?.toInt() ?? 0,
      draws: (json['draws'] as num?)?.toInt() ?? 0,
      winRate: (json['winRate'] as num?)?.toDouble() ?? 0,
      netTrophyDelta: (json['netTrophyDelta'] as num?)?.toInt() ?? 0,
      currentStreak: (json['currentStreak'] as num?)?.toInt() ?? 0,
      maxLossStreak: (json['maxLossStreak'] as num?)?.toInt() ?? 0,
      starPlayerCount: (json['starPlayerCount'] as num?)?.toInt() ?? 0,
      starPlayerRate: (json['starPlayerRate'] as num?)?.toDouble() ?? 0,
      topStarPlayerBrawler: json['topStarPlayerBrawler'] as String?,
      avgPowerDiff: (json['avgPowerDiff'] as num?)?.toDouble() ?? 0,
      avgTrophyDiff: (json['avgTrophyDiff'] as num?)?.toDouble() ?? 0,
      unfairMatchCount: (json['unfairMatchCount'] as num?)?.toInt() ?? 0,
      peakWindow: json['peakWindow'] is Map
          ? TimeWindowStatModel.fromJson(
              Map<String, dynamic>.from(json['peakWindow'] as Map))
          : null,
      tiltWindow: json['tiltWindow'] is Map
          ? TimeWindowStatModel.fromJson(
              Map<String, dynamic>.from(json['tiltWindow'] as Map))
          : null,
      timeWindows: ((json['timeWindows'] as List?) ?? const [])
          .map((e) => TimeWindowStatModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      bestTeammateName: tm?['name'] as String?,
      bestTeammateWinRate: (tm?['winRate'] as num?)?.toDouble(),
      premadeWinRate: (json['premadeWinRate'] as num?)?.toDouble(),
      soloWinRate: (json['soloWinRate'] as num?)?.toDouble(),
      bleedingMode: json['bleedingMode'] as String?,
      bleedingBrawler: json['bleedingBrawler'] as String?,
      tiltRisk: (json['tiltRisk'] as String?) ?? 'STABLE',
      recentResults: ((json['recentResults'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      summaryLineFa: (json['summaryLineFa'] as String?) ?? '',
      summaryLineEn: (json['summaryLineEn'] as String?) ?? '',
    );
  }
}

class LinkInspectionResultModel {
  const LinkInspectionResultModel({
    required this.originalUrl,
    required this.finalUrl,
    required this.finalHost,
    required this.verdict,
    required this.badgeFa,
    required this.badgeEn,
    required this.purposeFa,
    required this.purposeEn,
    required this.redFlagsFa,
    required this.redFlagsEn,
    required this.redirectChain,
    required this.isOfficialSupercell,
  });

  final String originalUrl;
  final String finalUrl;
  final String finalHost;
  final String verdict; // SAFE | SUSPICIOUS | SCAM
  final String badgeFa;
  final String badgeEn;
  final String purposeFa;
  final String purposeEn;
  final List<String> redFlagsFa;
  final List<String> redFlagsEn;
  final List<String> redirectChain;
  final bool isOfficialSupercell;

  factory LinkInspectionResultModel.fromJson(Map<String, dynamic> json) =>
      LinkInspectionResultModel(
        originalUrl: (json['originalUrl'] as String?) ?? '',
        finalUrl: (json['finalUrl'] as String?) ?? '',
        finalHost: (json['finalHost'] as String?) ?? '',
        verdict: (json['verdict'] as String?) ?? 'SUSPICIOUS',
        badgeFa: (json['badgeFa'] as String?) ?? '',
        badgeEn: (json['badgeEn'] as String?) ?? '',
        purposeFa: (json['purposeFa'] as String?) ?? '',
        purposeEn: (json['purposeEn'] as String?) ?? '',
        redFlagsFa: ((json['redFlagsFa'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        redFlagsEn: ((json['redFlagsEn'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        redirectChain: ((json['redirectChain'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        isOfficialSupercell: (json['isOfficialSupercell'] as bool?) ?? false,
      );
}
