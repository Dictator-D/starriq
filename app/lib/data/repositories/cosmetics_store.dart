import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class CosmeticsVaultModel {
  const CosmeticsVaultModel({
    this.rareSkins = 0,
    this.superRareSkins = 0,
    this.epicSkins = 0,
    this.mythicSkins = 0,
    this.legendarySkins = 0,
    this.hyperchargeSkins = 0,
    this.sprays = 0,
    this.pins = 0,
    this.profileIcons = 0,
    this.accountCreationYear,
  });

  final int rareSkins;
  final int superRareSkins;
  final int epicSkins;
  final int mythicSkins;
  final int legendarySkins;
  final int hyperchargeSkins;
  final int sprays;
  final int pins;
  final int profileIcons;
  final int? accountCreationYear;

  static const CosmeticsVaultModel empty = CosmeticsVaultModel();

  int get totalSkins =>
      rareSkins + superRareSkins + epicSkins + mythicSkins + legendarySkins + hyperchargeSkins;

  bool get hasAnyData =>
      totalSkins > 0 || sprays > 0 || pins > 0 || profileIcons > 0 || accountCreationYear != null;

  CosmeticsVaultModel copyWith({
    int? rareSkins,
    int? superRareSkins,
    int? epicSkins,
    int? mythicSkins,
    int? legendarySkins,
    int? hyperchargeSkins,
    int? sprays,
    int? pins,
    int? profileIcons,
    int? accountCreationYear,
    bool clearYear = false,
  }) =>
      CosmeticsVaultModel(
        rareSkins: rareSkins ?? this.rareSkins,
        superRareSkins: superRareSkins ?? this.superRareSkins,
        epicSkins: epicSkins ?? this.epicSkins,
        mythicSkins: mythicSkins ?? this.mythicSkins,
        legendarySkins: legendarySkins ?? this.legendarySkins,
        hyperchargeSkins: hyperchargeSkins ?? this.hyperchargeSkins,
        sprays: sprays ?? this.sprays,
        pins: pins ?? this.pins,
        profileIcons: profileIcons ?? this.profileIcons,
        accountCreationYear: clearYear ? null : (accountCreationYear ?? this.accountCreationYear),
      );

  factory CosmeticsVaultModel.fromJson(Map<String, dynamic> json) => CosmeticsVaultModel(
        rareSkins: (json['rareSkins'] as num?)?.toInt() ?? 0,
        superRareSkins: (json['superRareSkins'] as num?)?.toInt() ?? 0,
        epicSkins: (json['epicSkins'] as num?)?.toInt() ?? 0,
        mythicSkins: (json['mythicSkins'] as num?)?.toInt() ?? 0,
        legendarySkins: (json['legendarySkins'] as num?)?.toInt() ?? 0,
        hyperchargeSkins: (json['hyperchargeSkins'] as num?)?.toInt() ?? 0,
        sprays: (json['sprays'] as num?)?.toInt() ?? 0,
        pins: (json['pins'] as num?)?.toInt() ?? 0,
        profileIcons: (json['profileIcons'] as num?)?.toInt() ?? 0,
        accountCreationYear: (json['accountCreationYear'] as num?)?.toInt(),
      );

  Map<String, dynamic> toJson() => {
        'rareSkins': rareSkins,
        'superRareSkins': superRareSkins,
        'epicSkins': epicSkins,
        'mythicSkins': mythicSkins,
        'legendarySkins': legendarySkins,
        'hyperchargeSkins': hyperchargeSkins,
        'sprays': sprays,
        'pins': pins,
        'profileIcons': profileIcons,
        if (accountCreationYear != null) 'accountCreationYear': accountCreationYear,
      };
}

/// Honest user-synced Records Battle Card progression (official API does not expose Record Level/Points).
class RecordsVaultModel {
  const RecordsVaultModel({
    this.level = 0,
    this.points = 0,
    this.updatedAt,
  });

  final int level; // 0..12
  final int points;
  final String? updatedAt;

  static const RecordsVaultModel empty = RecordsVaultModel();
  bool get hasUserData => level > 0 || points > 0 || updatedAt != null;

  RecordsVaultModel copyWith({int? level, int? points, String? updatedAt}) =>
      RecordsVaultModel(
        level: level ?? this.level,
        points: points ?? this.points,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  factory RecordsVaultModel.fromJson(Map<String, dynamic> json) => RecordsVaultModel(
        level: ((json['level'] as num?)?.toInt() ?? 0).clamp(0, 12),
        points: ((json['points'] as num?)?.toInt() ?? 0).clamp(0, 1000000),
        updatedAt: json['updatedAt'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'level': level,
        'points': points,
        if (updatedAt != null) 'updatedAt': updatedAt,
      };
}

/// Export Studio toggles — Skins and Cosmetics are strictly OFF by default!
class ExportPreferencesModel {
  const ExportPreferencesModel({
    this.showClub = true,
    this.showFame = true,
    this.showRanked = true,
    this.showRecords = true,
    this.showPrestige = true,
    this.showCreationYear = true,
    this.showTrophyStats = true,
    this.showMiniChart = true,
    this.showSkins = false, // OFF by default per spec
    this.showCosmetics = false, // OFF by default per spec
    this.themeId = 'obsidian_gold',
  });

  final bool showClub;
  final bool showFame;
  final bool showRanked;
  final bool showRecords;
  final bool showPrestige;
  final bool showCreationYear;
  final bool showTrophyStats;
  final bool showMiniChart;
  final bool showSkins;
  final bool showCosmetics;
  final String themeId; // 'obsidian_gold' | 'royal_sapphire' | 'porcelain_light'

  static const ExportPreferencesModel defaults = ExportPreferencesModel();

  ExportPreferencesModel copyWith({
    bool? showClub,
    bool? showFame,
    bool? showRanked,
    bool? showRecords,
    bool? showPrestige,
    bool? showCreationYear,
    bool? showTrophyStats,
    bool? showMiniChart,
    bool? showSkins,
    bool? showCosmetics,
    String? themeId,
  }) =>
      ExportPreferencesModel(
        showClub: showClub ?? this.showClub,
        showFame: showFame ?? this.showFame,
        showRanked: showRanked ?? this.showRanked,
        showRecords: showRecords ?? this.showRecords,
        showPrestige: showPrestige ?? this.showPrestige,
        showCreationYear: showCreationYear ?? this.showCreationYear,
        showTrophyStats: showTrophyStats ?? this.showTrophyStats,
        showMiniChart: showMiniChart ?? this.showMiniChart,
        showSkins: showSkins ?? this.showSkins,
        showCosmetics: showCosmetics ?? this.showCosmetics,
        themeId: themeId ?? this.themeId,
      );

  factory ExportPreferencesModel.fromJson(Map<String, dynamic> json) => ExportPreferencesModel(
        showClub: (json['showClub'] as bool?) ?? true,
        showFame: (json['showFame'] as bool?) ?? true,
        showRanked: (json['showRanked'] as bool?) ?? true,
        showRecords: (json['showRecords'] as bool?) ?? true,
        showPrestige: (json['showPrestige'] as bool?) ?? true,
        showCreationYear: (json['showCreationYear'] as bool?) ?? true,
        showTrophyStats: (json['showTrophyStats'] as bool?) ?? true,
        showMiniChart: (json['showMiniChart'] as bool?) ?? true,
        showSkins: (json['showSkins'] as bool?) ?? false,
        showCosmetics: (json['showCosmetics'] as bool?) ?? false,
        themeId: (json['themeId'] as String?) ?? 'obsidian_gold',
      );

  Map<String, dynamic> toJson() => {
        'showClub': showClub,
        'showFame': showFame,
        'showRanked': showRanked,
        'showRecords': showRecords,
        'showPrestige': showPrestige,
        'showCreationYear': showCreationYear,
        'showTrophyStats': showTrophyStats,
        'showMiniChart': showMiniChart,
        'showSkins': showSkins,
        'showCosmetics': showCosmetics,
        'themeId': themeId,
      };
}

class CosmeticsStore {
  static const _kCosmetics = 'starriq_cosmetics_vault_v1';
  static const _kRecords = 'starriq_records_vault_v1';
  static const _kExportPrefs = 'starriq_export_prefs_v1';
  static const _kLightMode = 'starriq_light_theme_v1';

  Future<CosmeticsVaultModel> loadCosmetics() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kCosmetics);
    if (raw == null || raw.isEmpty) return CosmeticsVaultModel.empty;
    try {
      return CosmeticsVaultModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return CosmeticsVaultModel.empty;
    }
  }

  Future<void> saveCosmetics(CosmeticsVaultModel model) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kCosmetics, jsonEncode(model.toJson()));
  }

  Future<RecordsVaultModel> loadRecords() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kRecords);
    if (raw == null || raw.isEmpty) return RecordsVaultModel.empty;
    try {
      return RecordsVaultModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return RecordsVaultModel.empty;
    }
  }

  Future<void> saveRecords(RecordsVaultModel model) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kRecords, jsonEncode(model.toJson()));
  }

  Future<ExportPreferencesModel> loadExportPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kExportPrefs);
    if (raw == null || raw.isEmpty) return ExportPreferencesModel.defaults;
    try {
      return ExportPreferencesModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return ExportPreferencesModel.defaults;
    }
  }

  Future<void> saveExportPrefs(ExportPreferencesModel model) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kExportPrefs, jsonEncode(model.toJson()));
  }

  Future<bool> loadLightMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kLightMode) ?? false;
  }

  Future<void> saveLightMode(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kLightMode, enabled);
  }
}
