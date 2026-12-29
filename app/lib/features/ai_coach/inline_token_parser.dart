// Bulletproof parser for inline Generative UI tokens & clean markdown formatting
// inside StarrIQ Tactical Core prose (zero leaked backticks or raw markdown markers).
// Supported inline tokens:
//   [[brawler:NAME|P11|850]]
//   [[stat:LABEL|VALUE|DELTA]]
//   [[map:MAP_NAME|MODE]]
//   [[resource:TYPE|AMOUNT]]
//   [[action:ROUTE|LABEL]]

sealed class InlineSegment {
  const InlineSegment();
}

class TextSegment extends InlineSegment {
  const TextSegment(this.text);
  final String text;
}

class BoldTextSegment extends InlineSegment {
  const BoldTextSegment(this.text);
  final String text;
}

class BrawlerToken extends InlineSegment {
  const BrawlerToken({
    required this.name,
    required this.powerLabel,
    required this.trophiesLabel,
  });
  final String name;
  final String powerLabel;
  final String trophiesLabel;
}

class StatToken extends InlineSegment {
  const StatToken({
    required this.label,
    required this.value,
    this.delta = '',
  });
  final String label;
  final String value;
  final String delta;
}

class MapToken extends InlineSegment {
  const MapToken({
    required this.mapName,
    required this.modeName,
  });
  final String mapName;
  final String modeName;
}

class ResourceToken extends InlineSegment {
  const ResourceToken({
    required this.resourceType,
    required this.amount,
  });
  final String resourceType; // coins | gems | power_points | bling
  final String amount;
}

class ActionToken extends InlineSegment {
  const ActionToken({
    required this.route,
    required this.label,
  });
  final String route;
  final String label;
}

class InlineTokenParser {
  InlineTokenParser._();

  static final RegExp _tokenRegex = RegExp(
    r'\[\[(brawler|stat|map|resource|action):([^\]]+)\]\]',
    caseSensitive: false,
  );
  static final RegExp _backtickTokenRegex = RegExp(r'`(\[\[[^\]]+\]\])`');
  static final RegExp _boldRegex = RegExp(r'\*\*([^*]+)\*\*');
  static final RegExp _bulletLineRegex = RegExp(r'^\s*[-*]\s+', multiLine: true);
  static final RegExp _headingLineRegex = RegExp(r'^\s*#{1,4}\s+', multiLine: true);
  static final RegExp _strayBacktickRegex = RegExp(r'`([^`]+)`');

  /// Strips wrapping backticks around tokens, heading hashes, and bullet dashes.
  static String sanitizeProse(String input) {
    var out = input.replaceAllMapped(_backtickTokenRegex, (m) => m.group(1) ?? '');
    out = out.replaceAll(_headingLineRegex, '');
    out = out.replaceAll(_bulletLineRegex, '• ');
    out = out.replaceAllMapped(_strayBacktickRegex, (m) => m.group(1) ?? '');
    return out;
  }

  /// Buffers incomplete trailing `[[...` token during SSE streaming so partial syntax never flashes.
  static String trimIncompleteTokenForStream(String raw) {
    final openIdx = raw.lastIndexOf('[[');
    if (openIdx != -1) {
      final closeIdx = raw.indexOf(']]', openIdx);
      if (closeIdx == -1) {
        return raw.substring(0, openIdx);
      }
    }
    if (raw.endsWith('[')) {
      return raw.substring(0, raw.length - 1);
    }
    return raw;
  }

  static List<InlineSegment> parse(String input) {
    if (input.isEmpty) return const [];
    final cleaned = sanitizeProse(input);
    final segments = <InlineSegment>[];
    var cursor = 0;

    void appendFormattedText(String chunk) {
      if (chunk.isEmpty) return;
      var tCursor = 0;
      for (final bm in _boldRegex.allMatches(chunk)) {
        if (bm.start > tCursor) {
          final plain = chunk.substring(tCursor, bm.start);
          if (plain.isNotEmpty) segments.add(TextSegment(plain.replaceAll('**', '')));
        }
        final boldText = (bm.group(1) ?? '').trim();
        if (boldText.isNotEmpty) {
          segments.add(BoldTextSegment(boldText));
        }
        tCursor = bm.end;
      }
      if (tCursor < chunk.length) {
        final tail = chunk.substring(tCursor).replaceAll('**', '');
        if (tail.isNotEmpty) segments.add(TextSegment(tail));
      }
    }

    for (final match in _tokenRegex.allMatches(cleaned)) {
      if (match.start > cursor) {
        appendFormattedText(cleaned.substring(cursor, match.start));
      }

      final kind = (match.group(1) ?? '').toLowerCase().trim();
      final body = (match.group(2) ?? '').trim();
      final parts = body.split('|').map((p) => p.trim()).toList();

      switch (kind) {
        case 'brawler':
          final name = parts.isNotEmpty ? parts[0] : '';
          final lower = name.toLowerCase();
          if (name.isNotEmpty && lower != 'all' && lower != 'any' && lower != 'none') {
            segments.add(
              BrawlerToken(
                name: name,
                powerLabel: parts.length > 1 ? parts[1] : '',
                trophiesLabel: parts.length > 2 ? parts[2] : '',
              ),
            );
          } else if (name.isNotEmpty) {
            appendFormattedText(name);
          }
        case 'stat':
          if (parts.length >= 2) {
            segments.add(
              StatToken(
                label: parts[0],
                value: parts[1],
                delta: parts.length > 2 ? parts[2] : '',
              ),
            );
          } else {
            appendFormattedText(body);
          }
        case 'map':
          if (parts.isNotEmpty) {
            segments.add(
              MapToken(
                mapName: parts[0],
                modeName: parts.length > 1 ? parts[1] : '',
              ),
            );
          }
        case 'resource':
          if (parts.length >= 2) {
            segments.add(
              ResourceToken(
                resourceType: parts[0].toLowerCase(),
                amount: parts[1],
              ),
            );
          }
        case 'action':
          if (parts.length >= 2) {
            segments.add(
              ActionToken(
                route: parts[0],
                label: parts[1],
              ),
            );
          } else if (parts.length == 1) {
            segments.add(
              ActionToken(
                route: parts[0],
                label: parts[0],
              ),
            );
          }
        default:
          appendFormattedText(body);
      }

      cursor = match.end;
    }

    if (cursor < cleaned.length) {
      appendFormattedText(cleaned.substring(cursor));
    }

    return segments;
  }

  /// Strips token syntax and markdown cleanly for compact thread previews / exports.
  static String toPlainPreview(String input) {
    return sanitizeProse(input)
        .replaceAllMapped(_tokenRegex, (m) {
          final body = (m.group(2) ?? '').split('|');
          return body.isNotEmpty ? body.first.trim() : '';
        })
        .replaceAll('**', '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}
