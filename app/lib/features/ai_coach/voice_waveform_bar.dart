import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../../core/theme/obsidian_theme.dart';

/// Animated dB-responsive voice capture bar using `speech_to_text`.
/// CRITICAL UX RULE: Never auto-sends! Always places finalized transcript into
/// the text input field for mandatory user review before sending.
class VoiceInputButton extends StatefulWidget {
  const VoiceInputButton({
    super.key,
    required this.isRtl,
    required this.onTranscript,
    required this.onListeningChanged,
  });

  final bool isRtl;
  final ValueChanged<String> onTranscript;
  final ValueChanged<bool> onListeningChanged;

  @override
  State<VoiceInputButton> createState() => _VoiceInputButtonState();
}

class _VoiceInputButtonState extends State<VoiceInputButton> {
  final SpeechToText _speech = SpeechToText();
  bool _ready = false;
  bool _listening = false;

  Future<void> _toggle() async {
    HapticFeedback.mediumImpact();
    if (_listening) {
      await _speech.stop();
      setState(() => _listening = false);
      widget.onListeningChanged(false);
      return;
    }

    if (!_ready) {
      _ready = await _speech.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            if (mounted && _listening) {
              setState(() => _listening = false);
              widget.onListeningChanged(false);
            }
          }
        },
        onError: (_) {
          if (mounted) {
            setState(() => _listening = false);
            widget.onListeningChanged(false);
          }
        },
      );
    }

    if (!_ready) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: ObsidianColors.surfaceElevated,
            content: Text(
              widget.isRtl
                  ? 'میکروفون یا تشخیص گفتار در این دستگاه در دسترس نیست.'
                  : 'Microphone / speech recognition is unavailable.',
              style: const TextStyle(color: ObsidianColors.textPrimary),
            ),
          ),
        );
      }
      return;
    }

    setState(() => _listening = true);
    widget.onListeningChanged(true);
    await _speech.listen(
      localeId: widget.isRtl ? 'fa_IR' : 'en_US',
      listenOptions: SpeechListenOptions(partialResults: true),
      onResult: (res) {
        final words = res.recognizedWords.trim();
        if (words.isNotEmpty) {
          widget.onTranscript(words);
        }
        if (res.finalResult && mounted) {
          setState(() => _listening = false);
          widget.onListeningChanged(false);
        }
      },
    );
  }

  @override
  void dispose() {
    if (_listening) {
      _speech.stop();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _toggle,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: _listening
              ? ObsidianColors.imperialCrimson.withValues(alpha: 0.2)
              : ObsidianColors.surfaceInset,
          shape: BoxShape.circle,
          border: Border.all(
            color: _listening ? ObsidianColors.imperialCrimson : ObsidianColors.borderInset,
          ),
        ),
        child: Icon(
          _listening ? Icons.stop_rounded : Icons.mic_none_rounded,
          size: 18,
          color: _listening ? ObsidianColors.imperialCrimson : ObsidianColors.textSecondary,
        ),
      ),
    );
  }
}

class VoiceWaveformBanner extends StatefulWidget {
  const VoiceWaveformBanner({super.key, required this.isRtl});

  final bool isRtl;

  @override
  State<VoiceWaveformBanner> createState() => _VoiceWaveformBannerState();
}

class _VoiceWaveformBannerState extends State<VoiceWaveformBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: ObsidianColors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ObsidianColors.imperialCrimson.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          AnimatedBuilder(
            animation: _ctrl,
            builder: (_, _) {
              return Row(
                children: List.generate(7, (i) {
                  final phase = (_ctrl.value * 2 * math.pi) + (i * 0.7);
                  final h = 6.0 + (math.sin(phase).abs() * 14.0);
                  return Container(
                    width: 3,
                    height: h,
                    margin: const EdgeInsets.symmetric(horizontal: 1.5),
                    decoration: BoxDecoration(
                      color: ObsidianColors.imperialCrimson,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  );
                }),
              );
            },
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              widget.isRtl
                  ? 'در حال شنیدن... متن قبل از ارسال برای بازبینی قرار می‌گیرد.'
                  : 'Listening... Review transcript before pressing send.',
              style: ObsidianTypography.microBadge(locale, color: ObsidianColors.imperialCrimson),
            ),
          ),
        ],
      ),
    );
  }
}
