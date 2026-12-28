// Immutable domain models mirroring the Cloudflare Worker API and Rust engine outputs.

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
        favoriteBrawlerId: (json['favoriteBrawlerId'] as num?)?.toInt() ?? 16000085,
        favoriteBrawlerName: (json['favoriteBrawlerName'] as String?) ?? 'Kenji',
        favoriteBrawlerUrl: (json['favoriteBrawlerUrl'] as String?) ??
            'https://cdn.brawlify.com/brawlers/borderless/16000085.png',
        iconSlot1Url: (json['iconSlot1Url'] as String?) ??
            'https://cdn.brawlify.com/profile-icons/regular/28000593.png',
        iconSlot2Url: (json['iconSlot2Url'] as String?) ??
            'https://cdn.brawlify.com/profile-icons/regular/28000016.png',
        pinUrl: (json['pinUrl'] as String?) ??
            'https://cdn.brawlify.com/brawlers/emoji/16000085.png',
        title: (json['title'] as String?) ?? 'Born Bad',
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
    required this.rankedHighestTier,
    required this.rankedHighestElo,
    required this.rankedCurrentEmblemUrl,
    required this.rankedHighestEmblemUrl,
    required this.fameTier,
    required this.fameEmblemUrl,
    required this.prestigeCount,
    required this.prestigeEmblemUrl,
    required this.battleCard,
    required this.totalBrawlersInGame,
    required this.ownedBrawlersCount,
    required this.power11Count,
    required this.hyperchargeCount,
    required this.brawlers,
    required this.fetchedAt,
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
  final String rankedCurrentTier;
  final int rankedCurrentElo;
  final String rankedHighestTier;
  final int rankedHighestElo;
  final String rankedCurrentEmblemUrl;
  final String rankedHighestEmblemUrl;
  final String fameTier;
  final String fameEmblemUrl;
  final int prestigeCount;
  final String prestigeEmblemUrl;
  final BattleCardModel battleCard;
  final int totalBrawlersInGame;
  final int ownedBrawlersCount;
  final int power11Count;
  final int hyperchargeCount;
  final List<BrawlerModel> brawlers;
  final String fetchedAt;
  final bool isDemo;

  PlayerProfileModel copyWith({
    String? rankedCurrentTier,
    String? fameTier,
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
        rankedCurrentTier: rankedCurrentTier ?? this.rankedCurrentTier,
        rankedCurrentElo: rankedCurrentElo,
        rankedHighestTier: rankedHighestTier,
        rankedHighestElo: rankedHighestElo,
        rankedCurrentEmblemUrl: rankedCurrentEmblemUrl,
        rankedHighestEmblemUrl: rankedHighestEmblemUrl,
        fameTier: fameTier ?? this.fameTier,
        fameEmblemUrl: fameEmblemUrl,
        prestigeCount: prestigeCount ?? this.prestigeCount,
        prestigeEmblemUrl: prestigeEmblemUrl,
        battleCard: battleCard ?? this.battleCard,
        totalBrawlersInGame: totalBrawlersInGame,
        ownedBrawlersCount: ownedBrawlersCount,
        power11Count: power11Count,
        hyperchargeCount: hyperchargeCount,
        brawlers: brawlers,
        fetchedAt: fetchedAt,
        isDemo: isDemo,
      );

  factory PlayerProfileModel.fromJson(Map<String, dynamic> json) {
    final ranked = Map<String, dynamic>.from((json['ranked'] as Map?) ?? {});
    final fame = Map<String, dynamic>.from((json['fame'] as Map?) ?? {});
    final prestige = Map<String, dynamic>.from((json['prestige'] as Map?) ?? {});
    final battleCard =
        Map<String, dynamic>.from((json['battleCard'] as Map?) ?? {});
    return PlayerProfileModel(
      tag: (json['tag'] as String?) ?? '#STARRIQ',
      name: (json['name'] as String?) ?? 'Player',
      nameColor: (json['nameColor'] as String?) ?? '#00E5FF',
      iconUrl: (json['iconUrl'] as String?) ??
          'https://cdn.brawlify.com/profile-icons/regular/28000593.png',
      trophies: (json['trophies'] as num?)?.toInt() ?? 0,
      highestTrophies: (json['highestTrophies'] as num?)?.toInt() ?? 0,
      threeVsThreeVictories:
          (json['threeVsThreeVictories'] as num?)?.toInt() ?? 0,
      soloVictories: (json['soloVictories'] as num?)?.toInt() ?? 0,
      duoVictories: (json['duoVictories'] as num?)?.toInt() ?? 0,
      rankedCurrentTier: (ranked['currentTier'] as String?) ?? 'Legendary II',
      rankedCurrentElo: (ranked['currentElo'] as num?)?.toInt() ?? 7920,
      rankedHighestTier: (ranked['highestTier'] as String?) ?? 'Masters',
      rankedHighestElo: (ranked['highestElo'] as num?)?.toInt() ?? 8640,
      rankedCurrentEmblemUrl: (ranked['currentEmblemUrl'] as String?) ??
          'https://cdn.brawlify.com/ranked/regular/Legendary.png',
      rankedHighestEmblemUrl: (ranked['highestEmblemUrl'] as String?) ??
          'https://cdn.brawlify.com/ranked/regular/Masters.png',
      fameTier: (fame['tier'] as String?) ?? 'Solar Fame III',
      fameEmblemUrl: (fame['emblemUrl'] as String?) ??
          'https://cdn.brawlify.com/records/regular/11.png',
      prestigeCount: (prestige['count'] as num?)?.toInt() ?? 7,
      prestigeEmblemUrl: (prestige['emblemUrl'] as String?) ??
          'https://cdn.brawlify.com/prestiges/tiered/7.png',
      battleCard: BattleCardModel.fromJson(battleCard),
      totalBrawlersInGame: (json['totalBrawlersInGame'] as num?)?.toInt() ?? 109,
      ownedBrawlersCount: (json['ownedBrawlersCount'] as num?)?.toInt() ?? 0,
      power11Count: (json['power11Count'] as num?)?.toInt() ?? 0,
      hyperchargeCount: (json['hyperchargeCount'] as num?)?.toInt() ?? 0,
      brawlers: ((json['brawlers'] as List?) ?? const [])
          .map((e) => BrawlerModel.fromJson(Map<String, dynamic>.from(e as Map)))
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
        'ranked': {
          'currentTier': rankedCurrentTier,
          'currentElo': rankedCurrentElo,
          'highestTier': rankedHighestTier,
          'highestElo': rankedHighestElo,
          'currentEmblemUrl': rankedCurrentEmblemUrl,
          'highestEmblemUrl': rankedHighestEmblemUrl,
        },
        'fame': {'tier': fameTier, 'emblemUrl': fameEmblemUrl},
        'prestige': {'count': prestigeCount, 'emblemUrl': prestigeEmblemUrl},
        'battleCard': battleCard.toJson(),
        'totalBrawlersInGame': totalBrawlersInGame,
        'ownedBrawlersCount': ownedBrawlersCount,
        'power11Count': power11Count,
        'hyperchargeCount': hyperchargeCount,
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
    required this.modeName,
    required this.modeColor,
    required this.modeIconUrl,
    required this.mapName,
    required this.mapImageUrl,
    required this.endTime,
    required this.topMetaBrawlers,
  });

  final int slotId;
  final String modeName;
  final String modeColor;
  final String modeIconUrl;
  final String mapName;
  final String mapImageUrl;
  final DateTime endTime;
  final List<ActiveEventMetaBrawler> topMetaBrawlers;

  factory ActiveEventModel.fromJson(Map<String, dynamic> json) =>
      ActiveEventModel(
        slotId: (json['slotId'] as num?)?.toInt() ?? 0,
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
  });

  final int id;
  final String name;
  final int power;
  final String portraitUrl;

  factory BrawlerInlineRefModel.fromJson(Map<String, dynamic> json) =>
      BrawlerInlineRefModel(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: (json['name'] as String?) ?? '',
        power: (json['power'] as num?)?.toInt() ?? 11,
        portraitUrl: (json['portraitUrl'] as String?) ?? '',
      );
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
}

class ChatMessageModel {
  const ChatMessageModel({
    required this.id,
    required this.role,
    required this.text,
    required this.createdAt,
    this.imageBase64,
    this.toolEvents = const [],
    this.brawlerRefs = const [],
    this.isError = false,
  });

  final String id;
  final String role; // 'user' | 'assistant'
  final String text;
  final DateTime createdAt;
  final String? imageBase64;
  final List<ToolEventModel> toolEvents;
  final List<BrawlerInlineRefModel> brawlerRefs;
  final bool isError;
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

  final String engineSource; // 'python_live' | 'python_kv_pipeline' | 'worker_fallback'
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
