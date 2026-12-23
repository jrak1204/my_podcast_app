import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:podcast_search/podcast_search.dart';

import 'download_manager.dart';
import 'download_settings.dart';
import 'downloads_store.dart';
import 'player_service.dart';
import 'shows_store.dart';

/// The episodes a show set to [count] keeps downloaded: the first [count]
/// unplayed episodes with audio, in release order ([order] says which end
/// comes first). Episodes without a release date come last, in list order.
List<Episode> episodesToKeep(
  List<Episode> episodes, {
  required String feedUrl,
  required int count,
  required AutoDownloadOrder order,
  required bool Function(String episodeId) isPlayed,
}) {
  if (count <= 0) return const [];
  final unplayed = [
    for (final episode in episodes)
      if ((episode.contentUrl ?? '').isNotEmpty &&
          !isPlayed(DownloadManager.episodeIdFor(feedUrl, episode)))
        episode,
  ];
  final dated = unplayed.where((e) => e.publicationDate != null).toList();
  final undated = unplayed.where((e) => e.publicationDate == null);
  // List.sort isn't stable, so ties keep list order through their index.
  final place = {for (final (i, e) in dated.indexed) e: i};
  dated.sort((a, b) {
    final byDate = a.publicationDate!.compareTo(b.publicationDate!);
    final ordered = order == AutoDownloadOrder.oldestFirst ? byDate : -byDate;
    return ordered != 0 ? ordered : place[a]!.compareTo(place[b]!);
  });
  return [...dated, ...undated].take(count).toList();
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
      podcast ??= await Feed.loadFeed(url: feedUrl);
      final downloads = DownloadManager.instance;
      final player = PlayerService.instance;
      final keep = episodesToKeep(
        podcast.episodes,
        feedUrl: feedUrl,
        count: show.autoDownload,
        order: show.autoDownloadOrder,
        isPlayed: (id) => player.positionFor(id)?.finished ?? false,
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
