import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/starriq_models.dart';

class SmartMapPickModel {
  const SmartMapPickModel({
    required this.brawlerId,
    required this.name,
    required this.portraitUrl,
    required this.compositeScore,
    required this.power,
    required this.hasHypercharge,
    required this.trophies,
    required this.reasonFa,
    required this.reasonEn,
  });

  final int brawlerId;
  final String name;
  final String portraitUrl;
  final double compositeScore;
  final int power;
  final bool hasHypercharge;
  final int trophies;
  final String reasonFa;
  final String reasonEn;

  factory SmartMapPickModel.fromJson(Map<String, dynamic> json) => SmartMapPickModel(
        brawlerId: (json['brawlerId'] as num?)?.toInt() ?? 0,
        name: (json['name'] as String?) ?? '',
        portraitUrl: (json['portraitUrl'] as String?) ?? '',
        compositeScore: (json['compositeScore'] as num?)?.toDouble() ?? 0,
        power: (json['power'] as num?)?.toInt() ?? 1,
        hasHypercharge: (json['hasHypercharge'] as bool?) ?? false,
        trophies: (json['trophies'] as num?)?.toInt() ?? 0,
        reasonFa: (json['reasonFa'] as String?) ?? '',
        reasonEn: (json['reasonEn'] as String?) ?? '',
      );

  Map<String, dynamic> toJson() => {
        'brawlerId': brawlerId,
        'name': name,
        'portraitUrl': portraitUrl,
        'compositeScore': compositeScore,
        'power': power,
        'hasHypercharge': hasHypercharge,
        'trophies': trophies,
        'reasonFa': reasonFa,
        'reasonEn': reasonEn,
      };
}

class SmartMapAnalysisModel {
  const SmartMapAnalysisModel({
    required this.mapId,
    required this.mapName,
    required this.modeName,
    required this.archetype,
    required this.archetypeLabelFa,
    required this.archetypeLabelEn,
    required this.rosterHash,
    required this.picks,
    required this.avoidTipFa,
    required this.avoidTipEn,
  });

  final int mapId;
  final String mapName;
  final String modeName;
  final String archetype;
  final String archetypeLabelFa;
  final String archetypeLabelEn;
  final String rosterHash;
  final List<SmartMapPickModel> picks;
  final String avoidTipFa;
  final String avoidTipEn;

  factory SmartMapAnalysisModel.fromJson(Map<String, dynamic> json) => SmartMapAnalysisModel(
        mapId: (json['mapId'] as num?)?.toInt() ?? 0,
        mapName: (json['mapName'] as String?) ?? '',
        modeName: (json['modeName'] as String?) ?? '',
        archetype: (json['archetype'] as String?) ?? '',
        archetypeLabelFa: (json['archetypeLabelFa'] as String?) ?? '',
        archetypeLabelEn: (json['archetypeLabelEn'] as String?) ?? '',
        rosterHash: (json['rosterHash'] as String?) ?? '',
        picks: ((json['picks'] as List?) ?? const [])
            .map((e) => SmartMapPickModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        avoidTipFa: (json['avoidTipFa'] as String?) ?? '',
        avoidTipEn: (json['avoidTipEn'] as String?) ?? '',
      );

  Map<String, dynamic> toJson() => {
        'mapId': mapId,
        'mapName': mapName,
        'modeName': modeName,
        'archetype': archetype,
        'archetypeLabelFa': archetypeLabelFa,
        'archetypeLabelEn': archetypeLabelEn,
        'rosterHash': rosterHash,
        'picks': picks.map((p) => p.toJson()).toList(),
        'avoidTipFa': avoidTipFa,
        'avoidTipEn': avoidTipEn,
      };
}

/// Persistent cache for smart map analyses keyed strictly by `${mapId}_${rosterHash}`.
class MapAnalysisCache {
  static String computeRosterHash(List<BrawlerModel> roster) {
    final tokens = roster
        .map((b) => '${b.id}:${b.power}:${b.hasHypercharge ? 1 : 0}')
        .toList()
      ..sort();
    final key = tokens.join('|');
    var hash = 2166136261;
    for (var i = 0; i < key.length; i++) {
      hash ^= key.codeUnitAt(i);
      hash = (hash * 16777619) & 0xFFFFFFFF;
    }
    return hash.toRadixString(16);
  }

  static String _cacheKey(int mapId, String rosterHash) =>
      'starriq_map_analysis_v1_${mapId}_$rosterHash';

  Future<SmartMapAnalysisModel?> get(int mapId, String rosterHash) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cacheKey(mapId, rosterHash));
    if (raw == null || raw.isEmpty) return null;
    try {
      return SmartMapAnalysisModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> put(int mapId, String rosterHash, SmartMapAnalysisModel data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cacheKey(mapId, rosterHash), jsonEncode(data.toJson()));
  }
}
