import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../motion/starr_motion.dart';
import '../native/starr_native_bridge.dart';
import '../theme/obsidian_theme.dart';
import 'obsidian_primitives.dart';

/// Custom inline SVG visual guides (strictly zero keyboard emojis, zero neon).
/// Material 3 Expressive minimalist dark/light adaptive surfaces.

const String _svgStepProfileButton = '''
<svg viewBox="0 0 120 72" fill="none" xmlns="http://www.w3.org/2000/svg">
  <rect x="2" y="2" width="116" height="68" rx="12" fill="#101622" stroke="#2B3850" stroke-width="1.5"/>
  <rect x="10" y="10" width="38" height="22" rx="7" fill="#161F30" stroke="#EAB949" stroke-width="1.8"/>
  <circle cx="21" cy="21" r="6" fill="#EAB949" fill-opacity="0.25" stroke="#EAB949" stroke-width="1.4"/>
  <rect x="30" y="17" width="13" height="3.5" rx="1.7" fill="#F8FAFC" fill-opacity="0.85"/>
  <rect x="30" y="22.5" width="9" height="3" rx="1.5" fill="#9AA8C0" fill-opacity="0.7"/>
  <rect x="78" y="11" width="32" height="10" rx="5" fill="#1B2538"/>
  <circle cx="60" cy="46" r="11" fill="#1B2538" stroke="#32415C" stroke-width="1.2"/>
  <rect x="82" y="47" width="28" height="15" rx="6" fill="#2DD4BF" fill-opacity="0.22" stroke="#2DD4BF" stroke-width="1.2"/>
  <path d="M51 22 L62 22 L58 17 M62 22 L58 27" stroke="#EAB949" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" transform="rotate(180 56 22)"/>
</svg>
''';

const String _svgStepTagLocation = '''
<svg viewBox="0 0 120 72" fill="none" xmlns="http://www.w3.org/2000/svg">
  <rect x="2" y="2" width="116" height="68" rx="12" fill="#101622" stroke="#2B3850" stroke-width="1.5"/>
  <rect x="10" y="12" width="32" height="32" rx="9" fill="#1B2538" stroke="#3B82F6" stroke-width="1.4"/>
  <circle cx="26" cy="24" r="6" fill="#3B82F6" fill-opacity="0.35"/>
  <path d="M16 38 C18 32 34 32 36 38" fill="#3B82F6" fill-opacity="0.35"/>
  <rect x="10" y="49" width="44" height="14" rx="5" fill="#EAB949" fill-opacity="0.18" stroke="#EAB949" stroke-width="1.6"/>
  <text x="16" y="59" fill="#F7D77E" font-size="8.5" font-weight="700" font-family="monospace">#TAG</text>
  <rect x="52" y="15" width="56" height="7" rx="3.5" fill="#F8FAFC" fill-opacity="0.78"/>
  <rect x="52" y="27" width="36" height="5" rx="2.5" fill="#9AA8C0" fill-opacity="0.55"/>
  <rect x="62" y="49" width="46" height="14" rx="5" fill="#161F30" stroke="#2B3850" stroke-width="1.1"/>
</svg>
''';

const String _svgStepCopyPaste = '''
<svg viewBox="0 0 120 72" fill="none" xmlns="http://www.w3.org/2000/svg">
  <rect x="2" y="2" width="116" height="68" rx="12" fill="#101622" stroke="#2B3850" stroke-width="1.5"/>
  <rect x="12" y="20" width="96" height="32" rx="9" fill="#0B1019" stroke="#10B981" stroke-width="1.5"/>
  <rect x="19" y="27" width="18" height="18" rx="5" fill="#EAB949" fill-opacity="0.18" stroke="#EAB949" stroke-width="1.1"/>
  <text x="24" y="40" fill="#EAB949" font-size="11" font-weight="800" font-family="monospace">#</text>
  <rect x="44" y="33" width="38" height="6" rx="3" fill="#F8FAFC" fill-opacity="0.8"/>
  <circle cx="94" cy="36" r="8" fill="#10B981" fill-opacity="0.2" stroke="#10B981" stroke-width="1.3"/>
  <path d="M90.5 36 L93 38.5 L97.5 33.5" stroke="#10B981" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
''';

const String _svgXiaomiAutostart = '''
<svg viewBox="0 0 84 64" fill="none" xmlns="http://www.w3.org/2000/svg">
  <rect x="2" y="2" width="80" height="60" rx="12" fill="#101622" stroke="#2B3850" stroke-width="1.4"/>
  <rect x="14" y="22" width="56" height="20" rx="10" fill="#10B981" fill-opacity="0.22" stroke="#10B981" stroke-width="1.4"/>
  <circle cx="58" cy="32" r="7" fill="#10B981"/>
  <path d="M24 32 L30 28 L30 36 Z" fill="#10B981"/>
  <circle cx="38" cy="32" r="2.2" fill="#F8FAFC" fill-opacity="0.75"/>
</svg>
''';

const String _svgXiaomiBattery = '''
<svg viewBox="0 0 84 64" fill="none" xmlns="http://www.w3.org/2000/svg">
  <rect x="2" y="2" width="80" height="60" rx="12" fill="#101622" stroke="#2B3850" stroke-width="1.4"/>
  <rect x="18" y="21" width="44" height="22" rx="5" fill="#161F30" stroke="#EAB949" stroke-width="1.6"/>
  <rect x="63" y="28" width="4" height="8" rx="1.5" fill="#EAB949"/>
  <rect x="23" y="26" width="34" height="12" rx="2.5" fill="#EAB949" fill-opacity="0.28"/>
  <path d="M41 24 L35 33 H41 L39 40 L47 30 H41 Z" fill="#F7D77E"/>
</svg>
''';

const String _svgXiaomiLockRecents = '''
<svg viewBox="0 0 84 64" fill="none" xmlns="http://www.w3.org/2000/svg">
  <rect x="2" y="2" width="80" height="60" rx="12" fill="#101622" stroke="#2B3850" stroke-width="1.4"/>
  <rect x="22" y="12" width="40" height="40" rx="8" fill="#161F30" stroke="#3B82F6" stroke-width="1.4"/>
  <rect x="33" y="30" width="18" height="13" rx="3.5" fill="#3B82F6" fill-opacity="0.25" stroke="#60A5FA" stroke-width="1.4"/>
  <path d="M36.5 30 V25.5 C36.5 22.5 47.5 22.5 47.5 25.5 V30" stroke="#60A5FA" stroke-width="1.5" stroke-linecap="round"/>
  <circle cx="42" cy="36.5" r="2" fill="#F8FAFC"/>
</svg>
''';

const String _svgGuideBadgeIcon = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <rect x="3" y="3" width="18" height="18" rx="5" stroke="#EAB949" stroke-width="1.8"/>
  <path d="M9.5 9.5C9.5 8.1 10.6 7 12 7C13.4 7 14.5 8.1 14.5 9.5C14.5 10.7 13.7 11.4 12.8 11.9C12.2 12.2 12 12.7 12 13.3V13.8" stroke="#EAB949" stroke-width="1.8" stroke-linecap="round"/>
  <circle cx="12" cy="17" r="1" fill="#EAB949"/>
</svg>
''';

const String _svgBatteryShieldIcon = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M12 3L4.5 6V11.5C4.5 16.4 7.7 20.6 12 22C16.3 20.6 19.5 16.4 19.5 11.5V6L12 3Z" stroke="#2DD4BF" stroke-width="1.8" stroke-linejoin="round"/>
  <path d="M12.6 8.2L9.4 12.5H12.2L11.4 15.8L14.6 11.5H11.8L12.6 8.2Z" fill="#2DD4BF"/>
</svg>
''';

Widget guideIconBadge({bool isBattery = false, double size = 20}) {
  return SvgPicture.string(
    isBattery ? _svgBatteryShieldIcon : _svgGuideBadgeIcon,
    width: size,
    height: size,
  );
}

Future<void> showPlayerTagGuideSheet(BuildContext context, {required bool isRtl}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _PlayerTagGuideSheet(isRtl: isRtl),
  );
}

Future<void> showXiaomiBatteryGuideSheet(BuildContext context, {required bool isRtl}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _XiaomiBatteryGuideSheet(isRtl: isRtl),
  );
}

class _PlayerTagGuideSheet extends StatelessWidget {
  const _PlayerTagGuideSheet({required this.isRtl});
  final bool isRtl;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final isLight = Theme.of(context).brightness == Brightness.light;
    final surface = isLight ? ObsidianColors.lightSurfaceElevated : ObsidianColors.surfaceElevated;
    final primaryInk = isLight ? ObsidianColors.lightInkPrimary : ObsidianColors.textPrimary;
    final secondaryInk = isLight ? ObsidianColors.lightInkSecondary : ObsidianColors.textSecondary;
    final border = isLight ? ObsidianColors.lightBorder : ObsidianColors.borderElevated;

    final steps = isRtl
        ? [
            (
              '۱. پروفایل داخل بازی را باز کن',
              'در صفحه اصلی Brawl Stars، روی آیکون پروفایل گوشه بالا سمت چپ ضربه بزن.',
              _svgStepProfileButton,
            ),
            (
              '۲. پلیر آیدی را زیر آواتار پیدا کن',
              'در کارت پروفایل، دقیقاً زیر تصویر آیکون، کد انگلیسی شروع‌شده با علامت # نمایش داده می‌شود.',
              _svgStepTagLocation,
            ),
            (
              '۳. کپی کن و اینجا بچسبان',
              'روی همان کد بزن تا کپی شود و سپس در کادر ورود StarrIQ دکمه چسباندن را لمس کن.',
              _svgStepCopyPaste,
            ),
          ]
        : [
            (
              '1. Open your in-game profile',
              'From the Brawl Stars lobby, tap the profile badge in the top-left corner.',
              _svgStepProfileButton,
            ),
            (
              '2. Find your Player Tag under the avatar',
              'Directly below your profile icon you will see an uppercase code starting with #.',
              _svgStepTagLocation,
            ),
            (
              '3. Copy and paste it into StarrIQ',
              'Tap the tag to copy it, then hit the Paste button inside the onboarding field.',
              _svgStepCopyPaste,
            ),
          ];

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border(top: BorderSide(color: border)),
      ),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                guideIconBadge(size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isRtl ? 'راهنمای پیدا کردن پلیر آیدی' : 'Where to Find Your Player Tag',
                    style: ObsidianTypography.titleLarge(locale, color: primaryInk).copyWith(fontSize: 18),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              isRtl
                  ? 'در سه مرحله کوتاه کد اکانت خود را مستقیم از داخل بازی بردار.'
                  : 'Grab your official account tag from inside the game in three quick steps.',
              style: ObsidianTypography.bodyMedium(locale, color: secondaryInk),
            ),
            const SizedBox(height: 16),
            for (final step in steps) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isLight ? ObsidianColors.lightSurfacePrimary : ObsidianColors.surfacePrimary,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isLight ? ObsidianColors.lightBorder : ObsidianColors.borderSubtle),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SvgPicture.string(step.$3, width: 106, height: 64),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            step.$1,
                            style: ObsidianTypography.labelSmall(locale, color: primaryInk),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            step.$2,
                            style: ObsidianTypography.microBadge(locale, color: secondaryInk).copyWith(
                              fontSize: 11,
                              height: 1.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 6),
            PrimaryGradientButton(
              label: isRtl ? 'متوجه شدم' : 'Got It',
              backgroundColor: ObsidianColors.champagneGold,
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _XiaomiBatteryGuideSheet extends StatelessWidget {
  const _XiaomiBatteryGuideSheet({required this.isRtl});
  final bool isRtl;

  Future<void> _launch(BuildContext context, Future<bool> Function() action) async {
    HapticFeedback.selectionClick();
    final ok = await action();
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: ObsidianColors.surfaceElevated,
          content: Text(
            isRtl
                ? 'این میان‌بر فقط روی گوشی اندروید در دسترس است.'
                : 'This shortcut is available on Android devices.',
            style: const TextStyle(color: ObsidianColors.textPrimary),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final isLight = Theme.of(context).brightness == Brightness.light;
    final surface = isLight ? ObsidianColors.lightSurfaceElevated : ObsidianColors.surfaceElevated;
    final primaryInk = isLight ? ObsidianColors.lightInkPrimary : ObsidianColors.textPrimary;
    final secondaryInk = isLight ? ObsidianColors.lightInkSecondary : ObsidianColors.textSecondary;
    final border = isLight ? ObsidianColors.lightBorder : ObsidianColors.borderElevated;

    final cards = [
      (
        isRtl ? '۱. شروع خودکار (Autostart)' : '1. Enable Autostart',
        isRtl
            ? 'در HyperOS و MIUI، گزینه شروع خودکار پس‌زمینه برای StarrIQ را فعال کن تا اعلان‌های اخبار جدید مسدود نشوند.'
            : 'In HyperOS/MIUI, allow background Autostart for StarrIQ so real-time alerts arrive reliably.',
        _svgXiaomiAutostart,
        isRtl ? 'باز کردن تنظیمات Autostart' : 'Open Autostart Settings',
        StarrNativeBridge.instance.openXiaomiAutostartSettings,
      ),
      (
        isRtl ? '۲. بدون محدودیت باتری' : '2. No Battery Restrictions',
        isRtl
            ? 'در بخش باتری، وضعیت برنامه را روی «بدون محدودیت / No restrictions» قرار بده تا سیستم سرویس اعلان را نخواباند.'
            : 'Set battery saver for StarrIQ to "No restrictions" so the OS never kills push delivery.',
        _svgXiaomiBattery,
        isRtl ? 'باز کردن بهینه‌سازی باتری' : 'Open Battery Settings',
        StarrNativeBridge.instance.openBatteryOptimizationSettings,
      ),
      (
        isRtl ? '۳. قفل در برنامه‌های اخیر (Recents)' : '3. Lock App in Recents',
        isRtl
            ? 'در صفحه برنامه‌های اخیر، کارت StarrIQ را نگه دار (یا به پایین بکش) و آیکون قفل را بزن؛ همچنین اعلان‌ها را بررسی کن.'
            : 'In Recents, long-press or pull down the StarrIQ card and tap Lock. Also confirm system alerts are on.',
        _svgXiaomiLockRecents,
        isRtl ? 'باز کردن تنظیمات اعلان برنامه' : 'Open Notification Settings',
        StarrNativeBridge.instance.openNotificationSettings,
      ),
    ];

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border(top: BorderSide(color: border)),
      ),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                guideIconBadge(isBattery: true, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isRtl
                        ? 'تنظیمات باتری و اعلان (Xiaomi / Poco)'
                        : 'Xiaomi / Poco Battery & Alerts Guide',
                    style: ObsidianTypography.titleLarge(locale, color: primaryInk).copyWith(fontSize: 17.5),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              isRtl
                  ? 'در گوشی‌های شیائومی، ردمی و پوکو (HyperOS و MIUI) مدیریت باتری سخت‌گیرانه است. با این سه تنظیم اعلان‌های زنده بی‌وقفه می‌رسند.'
                  : 'Xiaomi, Redmi, and Poco aggressively pause background apps. Apply these three steps for uninterrupted live alerts.',
              style: ObsidianTypography.bodyMedium(locale, color: secondaryInk),
            ),
            const SizedBox(height: 14),
            for (final c in cards) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isLight ? ObsidianColors.lightSurfacePrimary : ObsidianColors.surfacePrimary,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isLight ? ObsidianColors.lightBorder : ObsidianColors.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SvgPicture.string(c.$3, width: 78, height: 60),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.$1, style: ObsidianTypography.labelSmall(locale, color: primaryInk)),
                              const SizedBox(height: 4),
                              Text(
                                c.$2,
                                style: ObsidianTypography.microBadge(locale, color: secondaryInk).copyWith(
                                  fontSize: 10.8,
                                  height: 1.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    StarrPressable(
                      borderRadius: 10,
                      onTap: () => _launch(context, c.$5),
                      child: Container(
                        height: 38,
                        decoration: BoxDecoration(
                          color: ObsidianColors.tacticalTeal.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: ObsidianColors.tacticalTeal.withValues(alpha: 0.35)),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          c.$4,
                          style: ObsidianTypography.microBadge(
                            locale,
                            color: isLight ? ObsidianColors.lightTeal : ObsidianColors.tacticalTeal,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            StarrPressable(
              borderRadius: 12,
              onTap: () => _launch(context, StarrNativeBridge.instance.openAppDetailsSettings),
              child: Container(
                height: 42,
                decoration: BoxDecoration(
                  color: isLight ? ObsidianColors.lightSurfaceInset : ObsidianColors.surfaceInset,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: isLight ? ObsidianColors.lightBorder : ObsidianColors.borderInset),
                ),
                alignment: Alignment.center,
                child: Text(
                  isRtl ? 'باز کردن اطلاعات برنامه (App Info)' : 'Open App Info',
                  style: ObsidianTypography.labelSmall(locale, color: primaryInk),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
