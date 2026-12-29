/// Pure-Dart Persian/Arabic contextual letter shaper, BiDi visual reorderer,
/// and directional-mark sanitizer specifically engineered for `package:pdf`.
///
/// Why this exists:
///   `package:pdf` renders glyph runs strictly left-to-right without HarfBuzz
///   shaping or full BiDi reordering. When Persian text is passed directly,
///   letters appear disconnected, reversed, and invisible Unicode direction
///   marks can render as stray boxes.
///
/// Guarantees:
///   1. Strips invisible directional control marks (`U+200E`, `U+200F`, `U+061C`,
///      `U+202A`–`U+202E`, `U+2066`–`U+2069`, `U+FEFF`).
///   2. STRICTLY preserves `U+200C` (Persian ZWNJ / نیم‌فاصله) during shaping so
///      compound words break joining properly, then removes the zero-width code
///      point from the final glyph list so PDF fonts never draw a missing glyph.
///   3. Shapes all Persian & Arabic letters into Unicode Presentation Forms
///      (verified present in bundled `Vazirmatn-Variable.ttf`), including
///      `پ`, `چ`, `ژ`, `گ`, `ک`, `ی`, `ه`, and Lam-Alef ligatures (`لا`, `لآ`, `لأ`, `لإ`).
///   4. Reorders mixed RTL/LTR runs (embedded tags, English names, numbers) so
///      visual output matches natural Persian reading order.
class PersianPdfShaper {
  PersianPdfShaper._();

  // [isolated, final, initial, medial] — null when letter does not connect to next.
  static const Map<int, List<int?>> _forms = {
    0x0621: [0xFE80, null, null, null], // HAMZA
    0x0622: [0xFE81, 0xFE82, null, null], // ALEF MADDA
    0x0623: [0xFE83, 0xFE84, null, null], // ALEF HAMZA ABOVE
    0x0624: [0xFE85, 0xFE86, null, null], // WAW HAMZA
    0x0625: [0xFE87, 0xFE88, null, null], // ALEF HAMZA BELOW
    0x0626: [0xFE89, 0xFE8A, 0xFE8B, 0xFE8C], // YEH HAMZA
    0x0627: [0xFE8D, 0xFE8E, null, null], // ALEF
    0x0628: [0xFE8F, 0xFE90, 0xFE91, 0xFE92], // BEH
    0x0629: [0xFE93, 0xFE94, null, null], // TEH MARBUTA
    0x062A: [0xFE95, 0xFE96, 0xFE97, 0xFE98], // TEH
    0x062B: [0xFE99, 0xFE9A, 0xFE9B, 0xFE9C], // THEH
    0x062C: [0xFE9D, 0xFE9E, 0xFE9F, 0xFEA0], // JEEM
    0x062D: [0xFEA1, 0xFEA2, 0xFEA3, 0xFEA4], // HAH
    0x062E: [0xFEA5, 0xFEA6, 0xFEA7, 0xFEA8], // KHAH
    0x062F: [0xFEA9, 0xFEAA, null, null], // DAL
    0x0630: [0xFEAB, 0xFEAC, null, null], // THAL
    0x0631: [0xFEAD, 0xFEAE, null, null], // REH
    0x0632: [0xFEAF, 0xFEB0, null, null], // ZAIN
    0x0633: [0xFEB1, 0xFEB2, 0xFEB3, 0xFEB4], // SEEN
    0x0634: [0xFEB5, 0xFEB6, 0xFEB7, 0xFEB8], // SHEEN
    0x0635: [0xFEB9, 0xFEBA, 0xFEBB, 0xFEBC], // SAD
    0x0636: [0xFEBD, 0xFEBE, 0xFEBF, 0xFEC0], // DAD
    0x0637: [0xFEC1, 0xFEC2, 0xFEC3, 0xFEC4], // TAH
    0x0638: [0xFEC5, 0xFEC6, 0xFEC7, 0xFEC8], // ZAH
    0x0639: [0xFEC9, 0xFECA, 0xFECB, 0xFECC], // AIN
    0x063A: [0xFECD, 0xFECE, 0xFECF, 0xFED0], // GHAIN
    0x0641: [0xFED1, 0xFED2, 0xFED3, 0xFED4], // FEH
    0x0642: [0xFED5, 0xFED6, 0xFED7, 0xFED8], // QAF
    0x0643: [0xFED9, 0xFEDA, 0xFEDB, 0xFEDC], // ARABIC KAF
    0x0644: [0xFEDD, 0xFEDE, 0xFEDF, 0xFEE0], // LAM
    0x0645: [0xFEE1, 0xFEE2, 0xFEE3, 0xFEE4], // MEEM
    0x0646: [0xFEE5, 0xFEE6, 0xFEE7, 0xFEE8], // NOON
    0x0647: [0xFEE9, 0xFEEA, 0xFEEB, 0xFEEC], // HEH
    0x0648: [0xFEED, 0xFEEE, null, null], // WAW
    0x0649: [0xFEEF, 0xFEF0, null, null], // ALEF MAKSURA
    0x064A: [0xFEF1, 0xFEF2, 0xFEF3, 0xFEF4], // ARABIC YEH
    0x067E: [0xFB56, 0xFB57, 0xFB58, 0xFB59], // PEH (پ)
    0x0686: [0xFB7A, 0xFB7B, 0xFB7C, 0xFB7D], // TCHEH (چ)
    0x0698: [0xFB8A, 0xFB8B, null, null], // JEH (ژ)
    0x06A9: [0xFB8E, 0xFB8F, 0xFB90, 0xFB91], // KEHEH (ک)
    0x06AF: [0xFB92, 0xFB93, 0xFB94, 0xFB95], // GAF (گ)
    0x06CC: [0xFBFC, 0xFBFD, 0xFBFE, 0xFBFF], // FARSI YEH (ی)
  };

  // Lam + Alef ligatures: [isolated, final]
  static const Map<int, List<int>> _lamAlef = {
    0x0622: [0xFEF5, 0xFEF6],
    0x0623: [0xFEF7, 0xFEF8],
    0x0625: [0xFEF9, 0xFEFA],
    0x0627: [0xFEFB, 0xFEFC],
  };

  static const Map<int, int> _mirrorBrackets = {
    0x0028: 0x0029, // ( -> )
    0x0029: 0x0028, // ) -> (
    0x005B: 0x005D, // [ -> ]
    0x005D: 0x005B, // ] -> [
    0x007B: 0x007D, // { -> }
    0x007D: 0x007B, // } -> {
    0x003C: 0x003E, // < -> >
    0x003E: 0x003C, // > -> <
  };

  static final RegExp _invisibleControlMarks = RegExp(
    r'[\u200E\u200F\u061C\u202A-\u202E\u2066-\u2069\uFEFF]',
  );

  static final RegExp _emojiStrip = RegExp(
    r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}]',
    unicode: true,
  );

  /// Strips invisible directional control marks while STRICTLY preserving `U+200C` (ZWNJ).
  static String stripDirectionalMarksPreserveZwnj(String input) {
    return input
        .replaceAll(_invisibleControlMarks, '')
        .replaceAll(_emojiStrip, '');
  }

  static bool _isArabicLetter(int cp) => _forms.containsKey(cp);
  static bool _isDiacritic(int cp) =>
      (cp >= 0x064B && cp <= 0x065F) || cp == 0x0670;

  static bool _isRtlCodePoint(int cp) {
    return _forms.containsKey(cp) ||
        (cp >= 0x0600 && cp <= 0x06FF && !_isPersianDigit(cp)) ||
        (cp >= 0xFB50 && cp <= 0xFDFF) ||
        (cp >= 0xFE70 && cp <= 0xFEFF);
  }

  static bool _isPersianDigit(int cp) => cp >= 0x06F0 && cp <= 0x06F9;
  static bool _isArabicDigit(int cp) => cp >= 0x0660 && cp <= 0x0669;

  static bool _isLtrChar(int cp) {
    return (cp >= 0x0041 && cp <= 0x005A) || // A-Z
        (cp >= 0x0061 && cp <= 0x007A) || // a-z
        (cp >= 0x0030 && cp <= 0x0039) || // 0-9
        _isPersianDigit(cp) ||
        _isArabicDigit(cp);
  }

  static bool _canConnectNext(int cp) {
    if (cp == 0x200C || cp == 0x0640) return cp == 0x0640;
    final f = _forms[cp];
    return f != null && f[2] != null;
  }

  static bool _canConnectPrev(int cp) {
    if (cp == 0x200C || cp == 0x0640) return cp == 0x0640;
    final f = _forms[cp];
    return f != null && f[1] != null;
  }

  static bool containsPersian(String input) {
    for (final cp in input.runes) {
      if (_isArabicLetter(cp)) return true;
    }
    return false;
  }

  /// Shapes Persian/Arabic letters contextually while respecting ZWNJ (`U+200C`)
  /// word-join breaks. Removes ZWNJ code points afterward so PDF fonts render cleanly.
  static String shapeContextual(String raw) {
    final cleaned = stripDirectionalMarksPreserveZwnj(raw);
    final runes = cleaned.runes.toList();
    final out = <int>[];

    int? prevNonDiacritic(int idx) {
      for (var j = idx - 1; j >= 0; j--) {
        if (!_isDiacritic(runes[j])) return runes[j];
      }
      return null;
    }

    int? nextNonDiacritic(int idx) {
      for (var j = idx + 1; j < runes.length; j++) {
        if (!_isDiacritic(runes[j])) return runes[j];
      }
      return null;
    }

    for (var i = 0; i < runes.length; i++) {
      final cp = runes[i];
      if (cp == 0x200C) {
        // ZWNJ already broke joining via prevNonDiacritic/nextNonDiacritic; drop zero-width char from output.
        continue;
      }

      // Lam + Alef ligature check
      if (cp == 0x0644) {
        final next = nextNonDiacritic(i);
        if (next != null && _lamAlef.containsKey(next)) {
          final prev = prevNonDiacritic(i);
          final joinPrev = prev != null && _canConnectNext(prev);
          out.add(_lamAlef[next]![joinPrev ? 1 : 0]);
          // Advance past the Alef (skipping any intermediate diacritic)
          var k = i + 1;
          while (k < runes.length && _isDiacritic(runes[k])) {
            k++;
          }
          i = k;
          continue;
        }
      }

      final f = _forms[cp];
      if (f == null) {
        out.add(cp);
        continue;
      }

      final prev = prevNonDiacritic(i);
      final next = nextNonDiacritic(i);
      final joinPrev = prev != null && _canConnectNext(prev) && _canConnectPrev(cp);
      final joinNext = next != null && _canConnectNext(cp) && _canConnectPrev(next);

      if (joinPrev && joinNext && f[3] != null) {
        out.add(f[3]!);
      } else if (joinPrev && f[1] != null) {
        out.add(f[1]!);
      } else if (joinNext && f[2] != null) {
        out.add(f[2]!);
      } else {
        out.add(f[0]!);
      }
    }

    return String.fromCharCodes(out);
  }

  /// Shapes and visually reorders a single line for strict LTR rendering in `package:pdf`.
  static String toPdfVisual(String raw, {bool forceRtl = false}) {
    final cleaned = stripDirectionalMarksPreserveZwnj(raw);
    if (!forceRtl && !containsPersian(cleaned)) {
      return cleaned;
    }

    final shaped = shapeContextual(cleaned);
    final runes = shaped.runes.toList();
    if (runes.isEmpty) return '';

    // Classify each rune as 'R' (RTL), 'L' (LTR token/number), or 'N' (neutral).
    final types = List<String>.generate(runes.length, (i) {
      final cp = runes[i];
      if (_isRtlCodePoint(cp)) return 'R';
      if (_isLtrChar(cp)) return 'L';
      return 'N';
    });

    // Resolve neutrals adjacent to same-direction characters; default to 'R' for RTL base lines.
    final resolved = List<String>.from(types);
    for (var i = 0; i < runes.length; i++) {
      if (resolved[i] != 'N') continue;
      final cp = runes[i];
      // Keep common numeric/tag punctuation attached inside LTR tokens (e.g., #TAG, 82,500, P3+, 3v3, 2026-12)
      final isTagOrNumJoiner =
          cp == 0x0023 || // #
          cp == 0x002C || // ,
          cp == 0x002E || // .
          cp == 0x002B || // +
          cp == 0x002D || // -
          cp == 0x002F || // /
          cp == 0x0025; // %
      String? prevStrong;
      for (var j = i - 1; j >= 0; j--) {
        if (types[j] != 'N') {
          prevStrong = types[j];
          break;
        }
      }
      String? nextStrong;
      for (var j = i + 1; j < runes.length; j++) {
        if (types[j] != 'N') {
          nextStrong = types[j];
          break;
        }
      }
      if (prevStrong == 'L' && nextStrong == 'L') {
        resolved[i] = 'L';
      } else if (isTagOrNumJoiner && nextStrong == 'L' && (prevStrong == null || prevStrong == 'R')) {
        // Leading '#' or '+' before an LTR tag/number stays attached to the LTR run.
        resolved[i] = cp == 0x0023 || cp == 0x002B ? 'L' : 'R';
      } else if (isTagOrNumJoiner && cp == 0x002B && prevStrong == 'L') {
        // Trailing '+' like P3+
        resolved[i] = 'L';
      } else {
        resolved[i] = 'R';
      }
    }

    // Group contiguous same-direction runs.
    final runs = <_BidiRun>[];
    var start = 0;
    while (start < runes.length) {
      final dir = resolved[start];
      var end = start + 1;
      while (end < runes.length && resolved[end] == dir) {
        end++;
      }
      runs.add(_BidiRun(dir, runes.sublist(start, end)));
      start = end;
    }

    // Base paragraph is RTL -> reverse run sequence; reverse characters inside RTL runs + mirror brackets.
    final buf = StringBuffer();
    for (final run in runs.reversed) {
      if (run.dir == 'R') {
        for (var i = run.codePoints.length - 1; i >= 0; i--) {
          final cp = run.codePoints[i];
          buf.writeCharCode(_mirrorBrackets[cp] ?? cp);
        }
      } else {
        for (final cp in run.codePoints) {
          buf.writeCharCode(cp);
        }
      }
    }
    return buf.toString();
  }
}

class _BidiRun {
  const _BidiRun(this.dir, this.codePoints);
  final String dir;
  final List<int> codePoints;
}
