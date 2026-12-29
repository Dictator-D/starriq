import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import '../../data/models/starriq_models.dart';

/// Persistent disk-backed asset cache & background preloader so navigating tabs
/// renders brawler portraits, maps, and official event/box art instantaneously.
class AssetPreloaderService {
  AssetPreloaderService._();

  static final CacheManager cacheManager = CacheManager(
    Config(
      'starriq_media_cache_v1',
      stalePeriod: const Duration(days: 14),
      maxNrOfCacheObjects: 650,
    ),
  );

  static final Set<String> _queuedUrls = <String>{};

  static Future<void> warmUrls(Iterable<String> urls, {int batchSize = 6}) async {
    final pending = urls
        .map((u) => u.trim())
        .where((u) => u.startsWith('http') && _queuedUrls.add(u))
        .toList();
    if (pending.isEmpty) return;

    for (var i = 0; i < pending.length; i += batchSize) {
      final slice = pending.skip(i).take(batchSize).toList();
      await Future.wait(
        slice.map(
          (url) => cacheManager.downloadFile(url).catchError((_) async {
            return FileInfo(
              await cacheManager.getSingleFile(url),
              FileSource.Cache,
              DateTime.now(),
              url,
            );
          }).then((_) => null, onError: (_) => null),
        ),
      );
    }
  }

  static Future<void> preloadEcosystem({
    PlayerProfileModel? player,
    List<ActiveEventModel> events = const [],
    SeasonModel? season,
    List<NewsArticleModel> news = const [],
  }) async {
    final urls = <String>[
      'https://cdn.brawlify.com/boxes/regular/1.png',
      'https://cdn.brawlify.com/boxes/regular/2.png',
      'https://cdn.brawlify.com/boxes/regular/4.png',
      'https://cdn.brawlify.com/boxes/regular/5.png',
      'https://cdn.brawlify.com/prestiges/regular/4.png',
      'https://cdn.brawlify.com/prestiges/regular/5.png',
      'https://cdn.brawlify.com/prestiges/regular/6.png',
      'https://cdn.brawlify.com/records/regular/1.png',
      'https://cdn.brawlify.com/records/regular/6.png',
      'https://cdn.brawlify.com/records/regular/12.png',
    ];

    if (player != null) {
      if (player.iconUrl.isNotEmpty) urls.add(player.iconUrl);
      if (player.club != null && player.club!.badgeUrl.isNotEmpty) {
        urls.add(player.club!.badgeUrl);
      }
      if (player.rankedCurrentEmblemUrl.isNotEmpty) {
        urls.add(player.rankedCurrentEmblemUrl);
      }
      if (player.rankedHighestEmblemUrl.isNotEmpty) {
        urls.add(player.rankedHighestEmblemUrl);
      }
      if (player.prestigeEmblemUrl.isNotEmpty) urls.add(player.prestigeEmblemUrl);
      for (final b in player.brawlers) {
        urls.add(b.portraitUrl);
      }
    }

    for (final ev in events) {
      if (ev.mapImageUrl.isNotEmpty) urls.add(ev.mapImageUrl);
      if (ev.modeIconUrl.isNotEmpty) urls.add(ev.modeIconUrl);
      for (final m in ev.topMetaBrawlers) {
        if (m.portraitUrl.isNotEmpty) urls.add(m.portraitUrl);
      }
    }

    if (season != null) {
      for (final sb in season.brawlersShowcase) {
        if (sb.portraitUrl.isNotEmpty) urls.add(sb.portraitUrl);
        if ((sb.boxImageUrl ?? '').isNotEmpty) urls.add(sb.boxImageUrl!);
      }
    }

    for (final n in news) {
      if (n.imageUrl.isNotEmpty) urls.add(n.imageUrl);
    }

    await warmUrls(urls, batchSize: 8);
  }

  static Future<void> clearCache() async {
    _queuedUrls.clear();
    await cacheManager.emptyCache();
  }
}
