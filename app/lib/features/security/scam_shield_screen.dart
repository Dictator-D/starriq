import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/motion/starr_motion.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/obsidian_theme.dart';
import '../../core/widgets/obsidian_primitives.dart';
import '../../data/models/starriq_models.dart';

/// Isolated Link & QR Scam Shield (v1.3.0):
/// Supports Paste/Clipboard, Live Camera QR (with Torch), and Gallery QR scanning.
class ScamShieldScreen extends StatefulWidget {
  const ScamShieldScreen({super.key, required this.appState});

  final StarrAppState appState;

  /// Client-side instant static pre-check (mirrors Worker rules for offline checks).
  static String quickClientClassify(String rawUrl) {
    final trimmed = rawUrl.trim().toLowerCase();
    final withScheme = trimmed.startsWith('http://') || trimmed.startsWith('https://')
        ? trimmed
        : 'https://$trimmed';
    final uri = Uri.tryParse(withScheme);
    if (uri == null || uri.host.isEmpty) return 'SCAM';
    final host = uri.host;
    const allowed = [
      'link.brawlstars.com',
      'store.supercell.com',
      'id.supercell.com',
      'event.supercell.com',
      'make.supercell.com',
      'creators.supercell.com',
      'brawlstars.com',
      'supercell.com',
    ];
    final isOfficial = allowed.any((a) => host == a || host.endsWith('.$a'));
    if (host.contains('xn--')) return 'SCAM';
    final scamRe = RegExp(
      r'bravv?l|braw1|superce11|supercel[^l]|free[-_]?gems|claim[-_]?gems|brawl[-_]?gems|starr[-_]?free',
    );
    if (!isOfficial && (scamRe.hasMatch(host) || scamRe.hasMatch(withScheme))) {
      return 'SCAM';
    }
    if (!isOfficial && RegExp(r'/(login|verify[-_]?id|signin|claim|free[-_]?gems|password)').hasMatch(uri.path)) {
      return 'SCAM';
    }
    if (isOfficial && uri.scheme == 'https') return 'SAFE';
    return 'SUSPICIOUS';
  }

  @override
  State<ScamShieldScreen> createState() => _ScamShieldScreenState();
}

class _ScamShieldScreenState extends State<ScamShieldScreen> {
  final TextEditingController _urlCtrl = TextEditingController();
  bool _checking = false;
  String? _error;
  LinkInspectionResultModel? _result;

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final txt = data?.text?.trim() ?? '';
    if (txt.isEmpty) return;
    HapticFeedback.selectionClick();
    _urlCtrl.text = txt;
    await _inspect(txt);
  }

  Future<void> _inspect([String? overrideUrl]) async {
    final url = (overrideUrl ?? _urlCtrl.text).trim();
    if (url.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _checking = true;
      _error = null;
      _result = null;
    });
    try {
      final res = await widget.appState.repository.inspectLink(url);
      if (mounted) {
        setState(() => _result = res);
        HapticFeedback.mediumImpact();
      }
    } catch (_) {
      final localVerdict = ScamShieldScreen.quickClientClassify(url);
      final isRtl = widget.appState.isRtl;
      if (mounted) {
        setState(() {
          _error = isRtl
              ? 'بررسی سروری در دسترس نبود؛ ارزیابی محلی انجام شد.'
              : 'Remote inspection unavailable; showing local static check.';
          _result = LinkInspectionResultModel(
            originalUrl: url,
            finalUrl: url,
            finalHost: Uri.tryParse(url.startsWith('http') ? url : 'https://$url')?.host ?? url,
            verdict: localVerdict,
            badgeFa: localVerdict == 'SAFE'
                ? 'رسمی و امن'
                : localVerdict == 'SCAM'
                    ? 'اسکم / خطرناک!'
                    : 'مشکوک / نیاز به احتیاط',
            badgeEn: localVerdict == 'SAFE'
                ? 'Official & Safe'
                : localVerdict == 'SCAM'
                    ? 'Phishing / Scam!'
                    : 'Suspicious / Unverified',
            purposeFa: localVerdict == 'SAFE'
                ? 'دامنه در لیست سفید رسمی Supercell قرار دارد.'
                : localVerdict == 'SCAM'
                    ? 'الگوی جعل یا وعده جم رایگان شناسایی شد.'
                    : 'خارج از لیست سفید رسمی — با احتیاط باز کنید.',
            purposeEn: localVerdict == 'SAFE'
                ? 'Verified official Supercell domain.'
                : localVerdict == 'SCAM'
                    ? 'Detected phishing or free-gems pattern.'
                    : 'Domain is outside the official Supercell allowlist.',
            redFlagsFa: const [],
            redFlagsEn: const [],
            redirectChain: [url],
            isOfficialSupercell: localVerdict == 'SAFE',
          );
        });
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _scanCameraQr() async {
    final code = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _QrCameraSheet(),
    );
    if (code != null && code.isNotEmpty) {
      _urlCtrl.text = code;
      await _inspect(code);
    }
  }

  Future<void> _scanGalleryQr() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery);
    if (file == null) return;
    final ctrl = MobileScannerController();
    try {
      final capture = await ctrl.analyzeImage(file.path);
      final raw = capture?.barcodes.firstOrNull?.rawValue ?? '';
      if (raw.isNotEmpty) {
        _urlCtrl.text = raw;
        await _inspect(raw);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: ObsidianColors.surfaceElevated,
            content: Text(
              widget.appState.isRtl
                  ? 'کد QR معتبری داخل تصویر پیدا نشد.'
                  : 'No QR code found in the selected image.',
              style: const TextStyle(color: ObsidianColors.textPrimary),
            ),
          ),
        );
      }
    } finally {
      await ctrl.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final l10n = AppLocalizations.of(context);
    final isRtl = widget.appState.isRtl;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final primaryInk = isLight ? ObsidianColors.lightInkPrimary : ObsidianColors.textPrimary;
    final secondaryInk = isLight ? ObsidianColors.lightInkSecondary : ObsidianColors.textSecondary;
    final inset = isLight ? ObsidianColors.lightSurfaceInset : ObsidianColors.surfaceInset;
    final border = isLight ? ObsidianColors.lightBorder : ObsidianColors.borderInset;

    final res = _result;
    final verdictColor = res == null
        ? ObsidianColors.tacticalTeal
        : res.verdict == 'SAFE'
            ? ObsidianColors.emeraldMint
            : res.verdict == 'SCAM'
                ? ObsidianColors.imperialCrimson
                : ObsidianColors.solarAmber;

    return Scaffold(
      body: ObsidianCanvas(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 16, 6),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(Icons.arrow_back_rounded, color: primaryInk),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Expanded(
                      child: Text(
                        l10n.scamShieldTitle,
                        style: ObsidianTypography.titleLarge(locale, color: primaryInk),
                      ),
                    ),
                    const Icon(Icons.shield_rounded, color: ObsidianColors.emeraldMint, size: 22),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 36),
                  children: [
                    GlassCard(
                      borderRadius: 20,
                      padding: const EdgeInsets.all(15),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            isRtl
                                ? 'هر لینک هدیه، QR یا سایت کلاب را قبل از باز کردن بررسی کن تا در دام فیشینگ نیفتی.'
                                : 'Inspect any reward link, QR code, or claim URL before opening it.',
                            style: ObsidianTypography.bodyMedium(locale, color: secondaryInk),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: inset,
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(color: border),
                            ),
                            child: Row(
                              textDirection: TextDirection.ltr,
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _urlCtrl,
                                    textDirection: TextDirection.ltr,
                                    style: ObsidianTypography.mono(fontSize: 12.5, color: primaryInk),
                                    decoration: const InputDecoration(
                                      border: InputBorder.none,
                                      hintText: 'https://link.brawlstars.com/...',
                                      hintStyle: TextStyle(color: ObsidianColors.textMuted, fontSize: 12),
                                    ),
                                    onSubmitted: (_) => _inspect(),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.content_paste_rounded, size: 18, color: ObsidianColors.champagneGold),
                                  onPressed: _paste,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          PrimaryGradientButton(
                            label: isRtl ? 'بررسی امنیتی لینک' : 'Inspect Link',
                            icon: Icons.verified_user_rounded,
                            backgroundColor: ObsidianColors.champagneGold,
                            isLoading: _checking,
                            onTap: _inspect,
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: StarrPressable(
                                  borderRadius: 12,
                                  onTap: _scanCameraQr,
                                  child: Container(
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: inset,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: border),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Icon(Icons.qr_code_scanner_rounded, size: 18, color: ObsidianColors.tacticalTeal),
                                        const SizedBox(width: 6),
                                        Text(
                                          isRtl ? 'اسکن QR دوربین' : 'Camera QR',
                                          style: ObsidianTypography.microBadge(locale, color: primaryInk),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: StarrPressable(
                                  borderRadius: 12,
                                  onTap: _scanGalleryQr,
                                  child: Container(
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: inset,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: border),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Icon(Icons.photo_library_rounded, size: 18, color: ObsidianColors.royalSapphireSoft),
                                        const SizedBox(width: 6),
                                        Text(
                                          isRtl ? 'QR از گالری' : 'Gallery QR',
                                          style: ObsidianTypography.microBadge(locale, color: primaryInk),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Text(_error!, style: ObsidianTypography.microBadge(locale, color: ObsidianColors.solarAmber)),
                    ],
                    if (res != null) ...[
                      const SizedBox(height: 14),
                      GlassCard(
                        borderRadius: 20,
                        borderColor: verdictColor.withValues(alpha: 0.55),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  res.verdict == 'SAFE'
                                      ? Icons.verified_rounded
                                      : res.verdict == 'SCAM'
                                          ? Icons.gpp_bad_rounded
                                          : Icons.warning_amber_rounded,
                                  color: verdictColor,
                                  size: 28,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isRtl ? res.badgeFa : res.badgeEn,
                                        style: ObsidianTypography.titleMedium(locale, color: verdictColor),
                                      ),
                                      LtrText(
                                        res.finalHost,
                                        style: ObsidianTypography.mono(fontSize: 11.5, color: secondaryInk),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              isRtl ? res.purposeFa : res.purposeEn,
                              style: ObsidianTypography.bodyMedium(locale, color: primaryInk),
                            ),
                            if ((isRtl ? res.redFlagsFa : res.redFlagsEn).isNotEmpty) ...[
                              const SizedBox(height: 10),
                              ...(isRtl ? res.redFlagsFa : res.redFlagsEn).map(
                                (f) => Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Icon(Icons.circle, size: 6, color: verdictColor),
                                      const SizedBox(width: 7),
                                      Expanded(
                                        child: Text(f, style: ObsidianTypography.microBadge(locale, color: verdictColor)),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                            if (res.redirectChain.length > 1) ...[
                              const SizedBox(height: 10),
                              Text(
                                isRtl ? 'زنجیره ریدایرکت:' : 'Redirect chain:',
                                style: ObsidianTypography.microBadge(locale, color: secondaryInk),
                              ),
                              const SizedBox(height: 4),
                              ...res.redirectChain.map(
                                (u) => Padding(
                                  padding: const EdgeInsets.only(bottom: 2),
                                  child: LtrText(
                                    u,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: ObsidianTypography.mono(fontSize: 10, color: secondaryInk),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QrCameraSheet extends StatefulWidget {
  const _QrCameraSheet();

  @override
  State<_QrCameraSheet> createState() => _QrCameraSheetState();
}

class _QrCameraSheetState extends State<_QrCameraSheet> {
  final MobileScannerController _ctrl = MobileScannerController();
  bool _popped = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.62,
      decoration: const BoxDecoration(
        color: ObsidianColors.canvasDeep,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          MobileScanner(
            controller: _ctrl,
            onDetect: (capture) {
              if (_popped) return;
              final val = capture.barcodes.firstOrNull?.rawValue ?? '';
              if (val.isNotEmpty) {
                _popped = true;
                Navigator.pop(context, val);
              }
            },
          ),
          Positioned(
            top: 12,
            right: 12,
            child: Row(
              children: [
                IconButton(
                  style: IconButton.styleFrom(backgroundColor: Colors.black54),
                  icon: const Icon(Icons.flash_on_rounded, color: ObsidianColors.champagneGold),
                  onPressed: () => _ctrl.toggleTorch(),
                ),
                const SizedBox(width: 6),
                IconButton(
                  style: IconButton.styleFrom(backgroundColor: Colors.black54),
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
