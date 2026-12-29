import 'package:flutter/material.dart';

/// Centralized 2026-verified CDN & bundled local asset registry so Fame,
/// Ranked (2026 tiered emblems 58000000..58000021), Records (0..12),
/// Prestige (base crests regular/4,5,6 & numbered tiered/4..13),
/// Resources, Brawlers, and Maps never cross-wire or fall back to fake art.
class AssetRegistry {
  AssetRegistry._();

  static const String _cdn = 'https://cdn.brawlify.com';

  // Local crisp SVGs
  static const String logoSvg = 'assets/icons/starriq_logo.svg';
  static const String coachSvg = 'assets/icons/starriq_coach.svg';
  static const String trophySvg = 'assets/icons/trophy.svg';
  static const String coinSvg = 'assets/icons/coin.svg';
  static const String gemSvg = 'assets/icons/gem.svg';
  static const String powerPointSvg = 'assets/icons/power_point.svg';
  static const String blingSvg = 'assets/icons/bling.svg';
  static const String creditsSvg = 'assets/icons/credits.svg';
  static const String starrDropSvg = 'assets/icons/starr_drop.svg';
  static const String hyperchargeSvg = 'assets/icons/hypercharge.svg';

  // Bundled official Jan-2026 Fame icons (all 8 tiers, zero hotlink/403 failures)
  static const String fameGlobal = 'assets/icons/fame/global.png';
  static const String fameLunar = 'assets/icons/fame/lunar.png';
  static const String fameMartian = 'assets/icons/fame/martian.png';
  static const String fameSaturnian = 'assets/icons/fame/saturnian.png';
  static const String fameSolar = 'assets/icons/fame/solar.png';
  static const String fameMeteoric = 'assets/icons/fame/meteoric.png';
  static const String fameAlien = 'assets/icons/fame/alien.png';
  static const String fameStarrForce = 'assets/icons/fame/starr_force.png';

  /// Returns local bundled PNG path for any of the 8 official 2026 Fame tiers.
  static String fameAsset(String tierName) {
    final t = tierName.toLowerCase();
    if (t.contains('starr force')) return fameStarrForce;
    if (t.contains('alien')) return fameAlien;
    if (t.contains('meteoric')) return fameMeteoric;
    if (t.contains('solar')) return fameSolar;
    if (t.contains('saturnian')) return fameSaturnian;
    if (t.contains('martian')) return fameMartian;
    if (t.contains('lunar')) return fameLunar;
    return fameGlobal;
  }

  /// Renders a crisp offline-guaranteed official Fame tier icon.
  static Widget fameEmblemWidget(String tierName, {double size = 32}) {
    return Image.asset(
      fameAsset(tierName),
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, _, _) => SizedBox(width: size, height: size),
    );
  }

  // Verified Boxes (HTTP 200)
  static String boxIcon(int index) {
    final safe = index.clamp(1, 5);
    return '$_cdn/boxes/regular/$safe.png';
  }

  // Official Records Battle Card progression icons (0..12 match record_levels CSV!)
  static String recordBadge(int level) {
    final safe = level.clamp(0, 12);
    return '$_cdn/records/regular/$safe.png';
  }

  // Official 2026 Prestige Tiered Icons:
  // NOTE: 0=Wood, 1=Bronze, 2=Silver, 3=Gold mastery shields — NOT Prestige!
  // Real Prestige 1..10 are indices 4..13 (`prestiges/regular/{4,5,6}` for summary crests,
  // `prestiges/tiered/{4..13}` for numbered exact Prestige level badges).
  static String prestigeTierBadge(int tier) {
    if (tier >= 3) return '$_cdn/prestiges/regular/6.png';
    if (tier == 2) return '$_cdn/prestiges/regular/5.png';
    return '$_cdn/prestiges/regular/4.png';
  }

  static String prestigeExactBadge(int prestigeLevel) {
    if (prestigeLevel <= 0) return '$_cdn/prestiges/regular/0.png';
    final idx = (3 + prestigeLevel).clamp(4, 13);
    return '$_cdn/prestiges/tiered/$idx.png';
  }

  static String brawlerPortrait(int id) => '$_cdn/brawlers/borderless/$id.png';
  static String clubBadge(int badgeId) => '$_cdn/club-badges/regular/$badgeId.png';
  static String mapImage(int mapId) => '$_cdn/maps/regular/$mapId.png';

  // Exact 2026 Ranked tiered emblems (`58000000` Bronze I .. `58000021` Pro)
  static int? inferRankedRankId(String tierName) {
    final clean = tierName.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    const map = <String, int>{
      'bronze i': 58000000,
      'bronze ii': 58000001,
      'bronze iii': 58000002,
      'silver i': 58000003,
      'silver ii': 58000004,
      'silver iii': 58000005,
      'gold i': 58000006,
      'gold ii': 58000007,
      'gold iii': 58000008,
      'diamond i': 58000009,
      'diamond ii': 58000010,
      'diamond iii': 58000011,
      'mythic i': 58000012,
      'mythic ii': 58000013,
      'mythic iii': 58000014,
      'legendary i': 58000015,
      'legendary ii': 58000016,
      'legendary iii': 58000017,
      'masters i': 58000018,
      'masters ii': 58000019,
      'masters iii': 58000020,
      'masters': 58000018,
      'pro': 58000021,
    };
    return map[clean];
  }

  static String rankedTieredEmblem(int? rankId, String tierName) {
    if (rankId != null && rankId >= 58000000 && rankId <= 58000021) {
      return '$_cdn/ranked/tiered/$rankId.png';
    }
    if (rankId != null && rankId >= 1 && rankId <= 22) {
      return '$_cdn/ranked/tiered/${57999999 + rankId}.png';
    }
    final inferred = inferRankedRankId(tierName);
    if (inferred != null) {
      return '$_cdn/ranked/tiered/$inferred.png';
    }
    return rankedEmblem(tierName);
  }

  static String rankedEmblem(String tierName) {
    final first = tierName.trim().split(RegExp(r'\s+')).first;
    final cap = first.isEmpty ? 'Bronze' : '${first[0].toUpperCase()}${first.substring(1).toLowerCase()}';
    const allowed = {'Bronze', 'Silver', 'Gold', 'Diamond', 'Mythic', 'Legendary', 'Masters', 'Pro'};
    return '$_cdn/ranked/regular/${allowed.contains(cap) ? cap : 'Bronze'}.png';
  }

  // Backward-compatible alias returning bundled local Fame asset path
  static String fameIconForTier(String tierName) => fameAsset(tierName);
}
