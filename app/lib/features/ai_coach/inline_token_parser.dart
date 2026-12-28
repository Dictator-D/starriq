// Defensive parser for inline Generative UI tokens inside StarrIQ Tactical Core prose.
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

  static List<InlineSegment> parse(String input) {
    if (input.isEmpty) return const [];
    final segments = <InlineSegment>[];
    var cursor = 0;

    for (final match in _tokenRegex.allMatches(input)) {
      if (match.start > cursor) {
        final chunk = input.substring(cursor, match.start);
        if (chunk.isNotEmpty) {
          segments.add(TextSegment(chunk));
        }
      }

      final kind = (match.group(1) ?? '').toLowerCase().trim();
      final body = (match.group(2) ?? '').trim();
      final parts = body.split('|').map((p) => p.trim()).toList();

      switch (kind) {
        case 'brawler':
          if (parts.isNotEmpty && parts[0].isNotEmpty) {
            segments.add(
              BrawlerToken(
                name: parts[0],
                powerLabel: parts.length > 1 ? parts[1] : '',
                trophiesLabel: parts.length > 2 ? parts[2] : '',
              ),
            );
          } else {
            segments.add(TextSegment(match.group(0) ?? ''));
          }
          break;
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
            segments.add(TextSegment(body));
          }
          break;
        case 'map':
          if (parts.isNotEmpty) {
            segments.add(
              MapToken(
                mapName: parts[0],
                modeName: parts.length > 1 ? parts[1] : '',
              ),
            );
          }
          break;
        case 'resource':
          if (parts.length >= 2) {
            segments.add(
              ResourceToken(
                resourceType: parts[0].toLowerCase(),
                amount: parts[1],
              ),
            );
          }
          break;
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
          break;
        default:
          segments.add(TextSegment(match.group(0) ?? ''));
      }

      cursor = match.end;
    }

    if (cursor < input.length) {
      final tail = input.substring(cursor);
      if (tail.isNotEmpty) {
        segments.add(TextSegment(tail));
      }
    }

    return segments;
  }

  /// Strips token syntax cleanly for compact thread previews / plain text export.
  static String toPlainPreview(String input) {
    return input.replaceAllMapped(_tokenRegex, (m) {
      final body = (m.group(2) ?? '').split('|');
      return body.isNotEmpty ? body.first.trim() : '';
    }).replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}
