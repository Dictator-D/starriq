/// Shared localization, power-level formatting, Persian relative timestamps,
/// and deep-link action label sanitization helpers (v1.4.0).
class StarrFormatters {
  StarrFormatters._();

  static const _faDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];

  /// Converts ASCII digits to Persian numerals when [isFa] is true.
  static String toLocalizedDigits(String input, {required bool isFa}) {
    if (!isFa) return input;
    final buf = StringBuffer();
    for (final code in input.codeUnits) {
      if (code >= 48 && code <= 57) {
        buf.write(_faDigits[code - 48]);
      } else {
        buf.writeCharCode(code);
      }
    }
    return buf.toString();
  }

  static String formatInt(int n, {bool isFa = false}) {
    final grouped = n.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]},',
        );
    return toLocalizedDigits(grouped, isFa: isFa);
  }

  /// Replaces raw `P11`/`P10`/`P9`/`P8` with natural Persian `لول ۱۱` etc.
  /// Keeps standard `P11` notation in English mode.
  static String formatPowerLabel(int power, {required bool isFa, bool orLower = false}) {
    if (!isFa) {
      return orLower ? '≤P$power' : 'P$power';
    }
    final numStr = toLocalizedDigits('$power', isFa: true);
    if (orLower) {
      return 'لول $numStr و پایین‌تر';
    }
    return 'لول $numStr';
  }

  /// Formats an upgrade transition like `لول ۹ ← ۱۱` (FA) or `P9 -> P11` (EN).
  static String formatPowerTransition(int from, int to, {required bool isFa}) {
    if (!isFa) return 'P$from → P$to';
    return 'لول ${toLocalizedDigits('$from', isFa: true)} به ${toLocalizedDigits('$to', isFa: true)}';
  }

  /// Formats power tokens returned by the AI inline token grammar (`P11`, `p10`, `Power 9`, etc.).
  static String localizePowerToken(String raw, {required bool isFa}) {
    final match = RegExp(r'^(?:p|power|lvl|level)\s*(\d{1,2})(\+?)$', caseSensitive: false)
        .firstMatch(raw.trim());
    if (match == null) return raw;
    final n = int.tryParse(match.group(1) ?? '');
    if (n == null) return raw;
    final plus = match.group(2) ?? '';
    if (!isFa) return 'P$n$plus';
    return 'لول ${toLocalizedDigits('$n', isFa: true)}$plus';
  }

  /// Live Persian/English relative timestamp label (e.g., `۱۲ دقیقه پیش`, `۳ ساعت پیش`, `دیروز`).
  static String formatRelativeTime(
    DateTime publishedAt, {
    required bool isFa,
    DateTime? now,
  }) {
    final ref = (now ?? DateTime.now()).toUtc();
    final target = publishedAt.toUtc();
    final diff = ref.difference(target);
    final seconds = diff.inSeconds;

    if (seconds < 60) {
      return isFa ? 'همین الان' : 'Just now';
    }
    if (diff.inMinutes < 60) {
      final m = diff.inMinutes;
      return isFa ? '${toLocalizedDigits('$m', isFa: true)} دقیقه پیش' : '${m}m ago';
    }
    if (diff.inHours < 24) {
      final h = diff.inHours;
      return isFa ? '${toLocalizedDigits('$h', isFa: true)} ساعت پیش' : '${h}h ago';
    }
    final days = diff.inDays;
    if (days == 1) {
      return isFa ? 'دیروز' : 'Yesterday';
    }
    if (days < 7) {
      return isFa ? '${toLocalizedDigits('$days', isFa: true)} روز پیش' : '${days}d ago';
    }
    if (days < 30) {
      final weeks = (days / 7).floor();
      return isFa ? '${toLocalizedDigits('$weeks', isFa: true)} هفته پیش' : '${weeks}w ago';
    }
    final months = (days / 30).floor().clamp(1, 24);
    return isFa ? '${toLocalizedDigits('$months', isFa: true)} ماه پیش' : '${months}mo ago';
  }

  /// Scrubs any accidental English snake_case internal route identifiers from prose.
  static String scrubInternalIdentifiersInProse(String text, {required bool isFa}) {
    const replacementsFa = <String, String>{
      'export_studio': 'استودیو گزارش و اشتراک',
      'scam_shield': 'سپر لینک و QR',
      'trophy_road': 'تروفی رود',
      'starr_road': 'براولر بلست',
      'brawler_blast': 'براولر بلست',
      'ai_coach': 'مربی StarrIQ',
      'stats_hub': 'آمار و نمودارها',
      'battlelog_roast_card': 'تحلیل بتل‌لاگ',
      'brawler_detail': 'صفحه براولر',
      'map_detail': 'صفحه مپ',
    };
    const replacementsEn = <String, String>{
      'export_studio': 'Export & Share Studio',
      'scam_shield': 'Link & QR Shield',
      'trophy_road': 'Trophy Road',
      'starr_road': 'Brawler Blast',
      'brawler_blast': 'Brawler Blast',
      'ai_coach': 'StarrIQ Coach',
      'stats_hub': 'Stats & Charts',
      'battlelog_roast_card': 'Battlelog Report',
      'brawler_detail': 'Brawler Detail',
      'map_detail': 'Map Detail',
    };
    final map = isFa ? replacementsFa : replacementsEn;
    var out = text;
    map.forEach((key, value) {
      out = out.replaceAll(RegExp('\\b$key\\b', caseSensitive: false), value);
    });
    return out;
  }
}

/// Maps internal AI/navigation route keys cleanly to localized user labels
/// so raw snake_case identifiers like `export_studio` never leak into UI chips.
class ActionLabelResolver {
  ActionLabelResolver._();

  static const Map<String, ({String fa, String en})> _routeLabels = {
    'dashboard': (fa: 'باز کردن خانه', en: 'Open Home'),
    'home': (fa: 'باز کردن خانه', en: 'Open Home'),
    'stats': (fa: 'آمار و نمودارها', en: 'Stats & Charts'),
    'stats_hub': (fa: 'آمار و نمودارها', en: 'Stats & Charts'),
    'charts': (fa: 'آمار و نمودارها', en: 'Stats & Charts'),
    'export_studio': (fa: 'استودیو گزارش و اشتراک', en: 'Export & Share Studio'),
    'export': (fa: 'استودیو گزارش و اشتراک', en: 'Export Studio'),
    'share': (fa: 'استودیو گزارش و اشتراک', en: 'Share Card'),
    'scam_shield': (fa: 'سپر لینک و QR', en: 'Link & QR Shield'),
    'brawlers': (fa: 'لیست براولرها', en: 'Brawlers Roster'),
    'roster': (fa: 'لیست براولرها', en: 'Brawlers Roster'),
    'maps': (fa: 'مپ‌های فعال', en: 'Active Maps'),
    'events': (fa: 'مپ‌های فعال', en: 'Active Maps'),
    'starr_road': (fa: 'براولر بلست', en: 'Brawler Blast'),
    'brawler_blast': (fa: 'براولر بلست', en: 'Brawler Blast'),
    'trophy_road': (fa: 'تروفی رود', en: 'Trophy Road'),
    'fame': (fa: 'مسیر فیم', en: 'Fame Timeline'),
    'records': (fa: 'کارت رکوردها', en: 'Records Progress'),
    'prestige': (fa: 'جزئیات پرستیژ', en: 'Prestige Breakdown'),
    'resources': (fa: 'مدیریت منابع', en: 'Resources Vault'),
    'vault': (fa: 'مدیریت منابع', en: 'Resources Vault'),
    'cosmetics': (fa: 'اسکین و کازمتیک', en: 'Cosmetics Vault'),
    'shop': (fa: 'تحلیل فروشگاه', en: 'Shop ROI'),
    'shop_roi': (fa: 'تحلیل فروشگاه', en: 'Shop ROI'),
    'club': (fa: 'جزئیات کلاب', en: 'Club Details'),
    'news': (fa: 'اخبار و رویدادها', en: 'News & Updates'),
    'season': (fa: 'اخبار و سیزن', en: 'Season & News'),
    'profile': (fa: 'پروفایل بازیکن', en: 'Player Profile'),
    'settings': (fa: 'تنظیمات برنامه', en: 'App Settings'),
    'memory': (fa: 'حافظه شخصی', en: 'Personal Memory'),
    'ai_coach': (fa: 'مربی StarrIQ', en: 'StarrIQ Coach'),
    'coach': (fa: 'مربی StarrIQ', en: 'StarrIQ Coach'),
  };

  /// Returns canonical route key stripping typos/aliases.
  static String normalizeRoute(String rawRoute) {
    final clean = rawRoute.trim().toLowerCase();
    if (clean.startsWith('brawler_detail:') || clean.startsWith('map_detail:')) {
      return clean;
    }
    return switch (clean) {
      'home' => 'dashboard',
      'stats_hub' || 'charts' => 'stats',
      'export' || 'share' || 'report' => 'export_studio',
      'security' || 'link_shield' => 'scam_shield',
      'roster' => 'brawlers',
      'events' => 'maps',
      'starr_road' => 'brawler_blast',
      'vault' || 'save_resources' || 'manage_resources' => 'resources',
      'shop' || 'shop_roi' => 'shop_roi',
      'season' => 'news',
      'coach' => 'ai_coach',
      _ => clean,
    };
  }

  /// Resolves a clean human-readable label; never returns raw snake_case keys.
  static String resolveLabel(String rawRoute, String rawLabel, {required bool isFa}) {
    final normalized = normalizeRoute(rawRoute);
    final baseRoute = normalized.split(':').first;
    final trimmedLabel = rawLabel.trim();
    final looksLikeInternalKey = trimmedLabel.isEmpty ||
        trimmedLabel.toLowerCase() == rawRoute.trim().toLowerCase() ||
        trimmedLabel.toLowerCase() == normalized ||
        RegExp(r'^[a-z0-9]+(?:_[a-z0-9]+)+(?::\S+)?$').hasMatch(trimmedLabel) ||
        trimmedLabel.toLowerCase().startsWith('brawler_detail:') ||
        trimmedLabel.toLowerCase().startsWith('map_detail:');

    if (!looksLikeInternalKey) {
      return StarrFormatters.scrubInternalIdentifiersInProse(trimmedLabel, isFa: isFa);
    }

    if (baseRoute == 'brawler_detail') {
      return isFa ? 'مشاهده براولر' : 'Inspect Brawler';
    }
    if (baseRoute == 'map_detail') {
      return isFa ? 'مشاهده مپ' : 'Inspect Map';
    }
    final mapped = _routeLabels[baseRoute];
    if (mapped != null) {
      return isFa ? mapped.fa : mapped.en;
    }
    return isFa ? 'باز کردن بخش' : 'Open Section';
  }
}
