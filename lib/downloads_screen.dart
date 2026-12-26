import 'dart:async';

import 'package:flutter/material.dart';
import 'package:podcast_search/podcast_search.dart';

import 'download_manager.dart';
import 'downloads_overview.dart';
import 'downloads_store.dart';
import 'episode_label.dart';
import 'episode_order.dart';
import 'mini_player.dart';
import 'player_service.dart';
import 'shows_store.dart';

/// Every download in one place, grouped by show, with how much room they take.
class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const DownloadsScreen());

  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  /// Null until read, so the list doesn't open in the wrong order.
  List<Show>? _shows;

  /// File sizes, keyed by episode ID. Filled in as they're read.
  final Map<String, int> _sizes = {};

  /// Each show's feed, once loaded, for the "E3:" labels and for playing.
  final Map<String, Podcast> _feeds = {};
  final Set<String> _loading = {};

  @override
  void initState() {
    super.initState();
    DownloadManager.instance.addListener(_readSizes);
    ShowsStore.changes.addListener(_readShows);
    _readShows();
    _readSizes();
  }

  @override
  void dispose() {
    DownloadManager.instance.removeListener(_readSizes);
    ShowsStore.changes.removeListener(_readShows);
    super.dispose();
  }

  Future<void> _readShows() async {
    try {
      final shows = await ShowsStore.all();
      if (!mounted) return;
      setState(() => _shows = shows);
      for (final show in shows) {
        unawaited(_loadFeed(show));
      }
    } catch (e) {
      debugPrint('Could not read your shows: $e');
    }
  }

  /// Reads the size of every finished download not measured yet.
  Future<void> _readSizes() async {
    final manager = DownloadManager.instance;
    final missing = manager.records
        .where(
          (r) =>
              r.status == DownloadStatus.downloaded &&
              !_sizes.containsKey(r.episodeId),
        )
        .toList();
    for (final r in missing) {
      _sizes[r.episodeId] = await manager.sizeOf(r);
    }
    if (mounted) setState(() {});
  }

  /// Loads a show's feed in the background, if it has downloads. Rows show
  /// plain titles until it arrives.
  Future<void> _loadFeed(Show show) async {
    final feedUrl = show.feedUrl;
    if (_feeds.containsKey(feedUrl) || !_loading.add(feedUrl)) return;
    final hasDownloads = DownloadManager.instance
        .recordsForFeed(feedUrl)
        .any((r) => r.status == DownloadStatus.downloaded);
    if (!hasDownloads) {
      _loading.remove(feedUrl);
      return;
    }
    try {
      final podcast = await Feed.loadFeed(url: feedUrl);
      if (mounted) setState(() => _feeds[feedUrl] = podcast);
    } catch (e) {
      debugPrint('Could not load ${show.title} for its labels: $e');
    } finally {
      _loading.remove(feedUrl);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// The feed's episode for a download, if the feed has loaded.
  Episode? _episodeFor(String feedUrl, String episodeId) {
    final podcast = _feeds[feedUrl];
    if (podcast == null) return null;
    for (final episode in podcast.episodes) {
      if (DownloadManager.episodeIdFor(feedUrl, episode) == episodeId) {
        return episode;
      }
    }
    return null;
  }

  /// Plays a download the way its show's list would: Play next episode then
  /// carries on in the show's sort. Without the feed (offline), it carries on
  /// through the show's downloads.
  Future<void> _play(ShowDownloads group, DownloadRecord record) async {
    try {
      var podcast = _feeds[group.feedUrl];
      var episode = _episodeFor(group.feedUrl, record.episodeId);
      if (podcast == null || episode == null) {
        final show =
            group.show ?? Show(feedUrl: group.feedUrl, title: group.title);
        podcast = await DownloadManager.instance.offlinePodcast(show);
        episode = podcast?.episodes
            .where(
              (e) =>
                  DownloadManager.episodeIdFor(group.feedUrl, e) ==
                  record.episodeId,
            )
            .firstOrNull;
      }
      if (podcast == null || episode == null) {
        _showMessage('Could not play that episode');
        return;
      }
      await PlayerService.instance.play(
        feedUrl: group.feedUrl,
        podcast: podcast,
        episode: episode,
        order: inReleaseOrder(
          podcast.episodes,
          group.show?.listSort ?? ReleaseOrder.oldestFirst,
        ),
      );
    } catch (e) {
      debugPrint('Playback failed: $e');
      if (mounted) _showMessage('Could not play that episode');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Downloads')),
      body: ListenableBuilder(
        listenable: Listenable.merge([
          DownloadManager.instance,
          PlayerService.instance,
        ]),
        builder: (context, _) {
          final shows = _shows;
          if (shows == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final overview = groupDownloads(
            shows: shows,
            records: DownloadManager.instance.records,
            sizeOf: (r) => _sizes[r.episodeId] ?? 0,
          );
          if (overview.isEmpty) return _empty();
          return ListView(
            children: [
              ListTile(
                title: Text(
                  '${episodeCount(overview.count)}, '
                  '${formatSize(overview.bytes)}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              for (final group in overview.shows) ..._showSection(group),
            ],
          );
        },
      ),
      bottomNavigationBar: const MiniPlayer(),
    );
  }

  Widget _empty() => const Center(
    child: Padding(
      padding: EdgeInsets.all(32),
      child: Text(
        'No downloads.\nDownload episodes from a show\'s list.',
        textAlign: TextAlign.center,
      ),
    ),
  );

  List<Widget> _showSection(ShowDownloads group) {
    final theme = Theme.of(context);
    final podcast = _feeds[group.feedUrl];
    final withSeason = podcast != null && hasSeveralSeasons(podcast.episodes);
    final currentId = PlayerService.instance.current?.episodeId;
    return [
      const Divider(height: 1),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(
          '${group.title}, ${episodeCount(group.records.length)}, '
          '${formatSize(group.bytes)}',
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
      ),
      for (final record in group.records)
        Builder(
          builder: (context) {
            final episode = _episodeFor(group.feedUrl, record.episodeId);
            final title = episode == null
                ? record.episodeTitle
                : numberedTitle(episode, withSeason: withSeason);
            final progress = PlayerService.instance
                .positionFor(record.episodeId)
                ?.progressLabel;
            final size = formatSize(_sizes[record.episodeId] ?? 0);
            return ListTile(
              title: Text(title),
              subtitle: Text(progress == null ? size : '$size · $progress'),
              selected: record.episodeId == currentId,
              onTap: () => _play(group, record),
            );
          },
        ),
    ];
  }
}
