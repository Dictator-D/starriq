/// Centralized HTTP-200-verified CDN & local asset registry so Fame, Ranked,
/// Records, Prestige Tier 1/2/3+, Resources, and Modes never cross-wire.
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

  // Verified Boxes (HTTP 200)
  static String boxIcon(int index) {
    final safe = index.clamp(1, 5);
    return '$_cdn/boxes/regular/$safe.png';
  }

  // Verified Record / Fame icons (HTTP 200 for 1..12; 13+ are 404!)
  static String recordBadge(int index) {
    final safe = index.clamp(1, 12);
    return '$_cdn/records/regular/$safe.png';
  }

  // Exact Prestige Tiered Badges (2026 rule: Tier 4+ MUST share Tier 3 Gold icon!)
  static String prestigeTierBadge(int tier) {
    if (tier >= 3) return '$_cdn/prestiges/tiered/3.png';
    if (tier == 2) return '$_cdn/prestiges/tiered/2.png';
    return '$_cdn/prestiges/tiered/1.png';
  }

  static String brawlerPortrait(int id) => '$_cdn/brawlers/borderless/$id.png';
  static String clubBadge(int badgeId) => '$_cdn/club-badges/regular/$badgeId.png';

  static String rankedEmblem(String tierName) {
    final first = tierName.trim().split(RegExp(r'\s+')).first;
    final cap = first.isEmpty ? 'Bronze' : '${first[0].toUpperCase()}${first.substring(1).toLowerCase()}';
    const allowed = {'Bronze', 'Silver', 'Gold', 'Diamond', 'Mythic', 'Legendary', 'Masters', 'Pro'};
    return '$_cdn/ranked/regular/${allowed.contains(cap) ? cap : 'Bronze'}.png';
  }

  static String fameIconForTier(String tierName) {
    final t = tierName.toLowerCase();
    if (t.contains('starr force')) return recordBadge(12);
    if (t.contains('alien')) return recordBadge(10);
    if (t.contains('meteoric')) return recordBadge(9);
    if (t.contains('solar')) return recordBadge(11);
    if (t.contains('saturnian')) return recordBadge(6);
    if (t.contains('martian')) return recordBadge(4);
    if (t.contains('lunar')) return recordBadge(2);
    return recordBadge(1);
  }
}
