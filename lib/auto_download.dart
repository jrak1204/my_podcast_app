import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:podcast_search/podcast_search.dart';

import 'download_manager.dart';
import 'download_settings.dart';
import 'episode_order.dart';
import 'feed_loader.dart';
import 'ignored_episodes.dart';
import 'downloads_store.dart';
import 'player_service.dart';
import 'shows_store.dart';

/// The episodes a show set to [count] keeps downloaded: the first [count]
/// unplayed episodes with audio that you haven't ignored, in release order ([order] says which end
/// comes first). Episodes without a release date come last, in list order.
List<Episode> episodesToKeep(
  List<Episode> episodes, {
  required String feedUrl,
  required int count,
  required ReleaseOrder order,
  required bool Function(String episodeId) isPlayed,
  bool Function(String episodeId)? isIgnored,
}) {
  if (count <= 0) return const [];
  bool wanted(Episode episode) {
    if ((episode.contentUrl ?? '').isEmpty) return false;
    final id = DownloadManager.episodeIdFor(feedUrl, episode);
    return !isPlayed(id) && !(isIgnored?.call(id) ?? false);
  }

  final unplayed = [
    for (final episode in episodes)
      if (wanted(episode)) episode,
  ];
  return inReleaseOrder(unplayed, order).take(count).toList();
}

/// Keeps each show's next episodes downloaded, while the app is open.
/// One shared instance (`AutoDownloader.instance`).
class AutoDownloader {
  AutoDownloader._();
  static final instance = AutoDownloader._();

  /// The check running for each show, so the same show isn't checked twice
  /// at once (which could start the same download twice).
  final Map<String, Future<void>> _running = {};

  /// Checks every show you've added, one after another.
  Future<void> checkAll() async {
    final List<Show> shows;
    try {
      shows = await ShowsStore.all();
    } catch (e) {
      debugPrint('Auto-download could not read shows: $e');
      return;
    }
    for (final show in shows) {
      await check(show.feedUrl);
    }
  }

  /// Checks one show and starts any missing downloads. Pass [podcast] when
  /// its feed has just loaded, to save loading it again. Never throws.
  Future<void> check(String feedUrl, {Podcast? podcast}) {
    final running = _running[feedUrl];
    if (running != null) return running;
    // A block body on purpose: remove() returns this same future, and
    // whenComplete waits for a future it is given, which would never end.
    final future = _check(feedUrl, podcast).whenComplete(() {
      _running.remove(feedUrl);
    });
    _running[feedUrl] = future;
    return future;
  }

  /// After an episode finishes: with "Delete played downloads" on, its
  /// download is deleted, whoever started it. Then the show is checked, so
  /// the next episode comes in. [stillLoaded] means nothing played after it.
  Future<void> episodeEnded(
    String feedUrl,
    String episodeId, {
    required bool stillLoaded,
  }) async {
    try {
      final downloads = DownloadManager.instance;
      final record = downloads.recordFor(episodeId);
      if (record != null && DownloadSettings.instance.deletePlayed) {
        // It is still in the player, which would replay the deleted file:
        // unload it first, as deleting a playing episode's download does.
        if (stillLoaded) await PlayerService.instance.stopIfCurrent(episodeId);
        await downloads.delete(episodeId);
        if (record.status == DownloadStatus.downloading) {
          await downloads.cancel(episodeId);
        }
      }
    } catch (e) {
      debugPrint('Could not delete the played download $episodeId: $e');
    }
    await check(feedUrl);
  }

  Future<void> _check(String feedUrl, Podcast? podcast) async {
    try {
      final show = await ShowsStore.find(feedUrl);
      if (show == null || show.autoDownload == 0) return;
      debugPrint('Auto-download: checking ${show.title}');
      podcast ??= await loadFeed(feedUrl);
      final downloads = DownloadManager.instance;
      final player = PlayerService.instance;
      final limit = DownloadSettings.instance.storageLimitGb;
      if (isOverStorageLimit(await downloads.totalBytes(), limit)) {
        // Paused until deleting brings the total back under the limit.
        debugPrint('Auto-download: over the $limit GB limit, paused');
        return;
      }
      final keep = episodesToKeep(
        podcast.episodes,
        feedUrl: feedUrl,
        count: show.autoDownload,
        order: show.autoDownloadOrder,
        isPlayed: (id) => player.positionFor(id)?.finished ?? false,
        isIgnored: IgnoredEpisodes.instance.isIgnored,
      );
      for (final episode in keep) {
        final id = DownloadManager.episodeIdFor(feedUrl, episode);
        final status = downloads.recordFor(id)?.status;
        // A failed one is tried again, once per check.
        if (status == DownloadStatus.downloaded ||
            status == DownloadStatus.downloading) {
          continue;
        }
        await downloads.start(
          feedUrl: feedUrl,
          showTitle: show.title,
          episode: episode,
          auto: true,
        );
      }
    } catch (e) {
      // Offline, or the feed didn't load: the next check tries again.
      debugPrint('Auto-download check of $feedUrl failed: $e');
    }
  }
}
