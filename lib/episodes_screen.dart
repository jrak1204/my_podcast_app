import 'dart:async';

import 'package:flutter/material.dart';
import 'package:podcast_search/podcast_search.dart';

import 'auto_download.dart';
import 'download_manager.dart';
import 'downloads_store.dart';
import 'episode_label.dart';
import 'episode_order.dart';
import 'mini_player.dart';
import 'player_service.dart';
import 'shows_store.dart';
import 'up_next.dart';

/// One show's episodes: tap to play, button at the right to download.
class EpisodesScreen extends StatefulWidget {
  const EpisodesScreen({
    super.key,
    required this.podcast,
    required this.feedUrl,
  });

  final Podcast podcast;
  final String feedUrl;

  @override
  State<EpisodesScreen> createState() => _EpisodesScreenState();
}

class _EpisodesScreenState extends State<EpisodesScreen> {
  /// Whether this is one of your shows. Null until we know, so the Add
  /// button doesn't flash up for a show you already have.
  bool? _isMine;

  /// How the list is sorted: your show's saved choice, oldest first until
  /// it's known (and for shows you haven't added).
  ReleaseOrder _sort = ReleaseOrder.oldestFirst;

  @override
  void initState() {
    super.initState();
    ShowsStore.changes.addListener(_checkIsMine);
    _checkIsMine();
    DownloadManager.instance.fillReleaseDates(
      widget.feedUrl,
      widget.podcast.episodes,
    );
  }

  @override
  void dispose() {
    ShowsStore.changes.removeListener(_checkIsMine);
    super.dispose();
  }

  Future<void> _checkIsMine() async {
    try {
      final show = await ShowsStore.find(widget.feedUrl);
      if (!mounted) return;
      final wasMine = _isMine;
      setState(() {
        _isMine = show != null;
        // First look: open the list the way you left it.
        if (wasMine == null && show != null) _sort = show.listSort;
      });
      // Just added: keep the sort you were browsing with.
      if (wasMine == false && show != null && show.listSort != _sort) {
        unawaited(ShowsStore.setListSort(widget.feedUrl, _sort));
      }
      // Opening one of your shows, or just adding it: top up its downloads.
      if (show != null && wasMine != true) {
        unawaited(
          AutoDownloader.instance.check(
            widget.feedUrl,
            podcast: widget.podcast,
          ),
        );
      }
    } catch (e) {
      debugPrint('Could not look up this show: $e');
    }
  }

  /// Sorts the list, and remembers it for one of your shows.
  void _setSort(ReleaseOrder sort) {
    if (sort == _sort) return;
    setState(() => _sort = sort);
    if (_isMine == true) {
      unawaited(
        ShowsStore.setListSort(widget.feedUrl, sort).catchError((Object e) {
          debugPrint('Could not save the sort: $e');
        }),
      );
    }
  }

  /// Adds this show to your shows. Returns false if it could not be saved.
  Future<bool> _addShow() async {
    try {
      await ShowsStore.save(Show.fromPodcast(widget.podcast, widget.feedUrl));
    } catch (e) {
      debugPrint('Could not add this show: $e');
      if (mounted) _showMessage('Could not add this podcast');
      return false;
    }
    if (mounted) _showMessage('Added to your podcasts');
    return true;
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _play(Episode episode) async {
    final url = episode.contentUrl;
    if (url == null || url.isEmpty) {
      _showMessage('This episode has no audio');
      return;
    }
    try {
      await PlayerService.instance.play(
        feedUrl: widget.feedUrl,
        podcast: widget.podcast,
        episode: episode,
        order: inReleaseOrder(widget.podcast.episodes, _sort),
      );
    } catch (e) {
      debugPrint('Playback failed: $e');
      if (!mounted) return;
      _showMessage('Could not play that episode');
    }
  }

  Future<void> _startDownload(Episode episode) async {
    // A download is only reachable offline through its show on Home, so
    // downloading from a show you haven't added also adds it.
    if (_isMine != true && !await _addShow()) return;
    final ok = await DownloadManager.instance.start(
      feedUrl: widget.feedUrl,
      showTitle: widget.podcast.title ?? widget.feedUrl,
      episode: episode,
    );
    if (!ok && mounted) _showMessage('Could not start that download');
  }

  Future<void> _confirmDelete(Episode episode, String episodeId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this download?'),
        content: Text(episode.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    // Deleting the episode that is playing stops playback.
    await PlayerService.instance.stopIfCurrent(episodeId);
    await DownloadManager.instance.delete(episodeId);
  }

  /// Long-press menu: put the episode in the queue.
  Future<void> _showQueueActions(Episode episode) async {
    final item = QueuedEpisode.from(
      feedUrl: widget.feedUrl,
      podcast: widget.podcast,
      episode: episode,
    );
    // No audio, or it's playing now: nothing to queue.
    if (item == null ||
        PlayerService.instance.current?.episodeId == item.episodeId) {
      return;
    }
    final place = await showModalBottomSheet<QueuePlace>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: Text(episode.title)),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.playlist_play),
              title: const Text('Play next'),
              onTap: () => Navigator.of(context).pop(QueuePlace.next),
            ),
            ListTile(
              leading: const Icon(Icons.playlist_add),
              title: const Text('Add to queue'),
              onTap: () => Navigator.of(context).pop(QueuePlace.last),
            ),
          ],
        ),
      ),
    );
    if (place == null || !mounted) return;
    // Queued episodes are reached through their show, so queuing adds it.
    if (_isMine != true && !await _addShow()) return;
    try {
      await UpNext.instance.add(item, place);
    } catch (e) {
      debugPrint('Could not save the queue: $e');
      if (mounted) _showMessage('Could not save your queue');
      return;
    }
    if (mounted) {
      _showMessage(
        place == QueuePlace.next ? 'Playing next' : 'Added to your queue',
      );
    }
  }

  /// The button at the right of an episode row, showing its download state.
  Widget _downloadButton(Episode episode) {
    if (episode.contentUrl == null || episode.contentUrl!.isEmpty) {
      return const SizedBox.shrink();
    }
    final manager = DownloadManager.instance;
    final id = DownloadManager.episodeIdFor(widget.feedUrl, episode);
    final record = manager.recordFor(id);

    switch (record?.status) {
      case null:
        return IconButton(
          tooltip: 'Download',
          icon: const Icon(Icons.download_outlined),
          onPressed: () => _startDownload(episode),
        );
      case DownloadStatus.downloading:
        final progress = manager.progressFor(id);
        return IconButton(
          tooltip: 'Cancel download',
          onPressed: () => manager.cancel(id),
          icon: SizedBox(
            width: 24,
            height: 24,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  // No progress yet means "starting": an endless spinner.
                  value: (progress == null || progress == 0) ? null : progress,
                  strokeWidth: 2.5,
                ),
                const Icon(Icons.stop, size: 12),
              ],
            ),
          ),
        );
      case DownloadStatus.downloaded:
        return IconButton(
          tooltip: 'Delete download',
          icon: const Icon(Icons.check_circle, color: Colors.green),
          onPressed: () => _confirmDelete(episode, id),
        );
      case DownloadStatus.failed:
        return IconButton(
          tooltip: 'Retry download',
          icon: const Icon(Icons.refresh),
          onPressed: () => _startDownload(episode),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final episodes = inReleaseOrder(widget.podcast.episodes, _sort);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.podcast.title ?? 'Episodes'),
        actions: [
          PopupMenuButton<ReleaseOrder>(
            icon: const Icon(Icons.sort),
            tooltip: 'Sort',
            onSelected: _setSort,
            itemBuilder: (context) => [
              for (final order in ReleaseOrder.values)
                CheckedPopupMenuItem(
                  value: order,
                  checked: order == _sort,
                  child: Text(order.label),
                ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          if (_isMine == false)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _addShow,
                  icon: const Icon(Icons.add),
                  label: const Text('Add to your podcasts'),
                ),
              ),
            ),
          Expanded(
            // Wait for your saved sort, so the list doesn't jump.
            child: _isMine == null
                ? const SizedBox.shrink()
                : episodes.isEmpty
                ? const Center(child: Text('No episodes found'))
                : _episodeList(episodes),
          ),
        ],
      ),
      bottomNavigationBar: const MiniPlayer(),
    );
  }

  Widget _episodeList(List<Episode> episodes) {
    final withSeason = hasSeveralSeasons(episodes);
    // Rebuilds the list whenever a download starts, moves or finishes.
    return ListenableBuilder(
      listenable: Listenable.merge([
        DownloadManager.instance,
        PlayerService.instance,
      ]),
      builder: (context, _) {
        final currentId = PlayerService.instance.current?.episodeId;
        return ListView.separated(
          itemCount: episodes.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final episode = episodes[index];
            final id = DownloadManager.episodeIdFor(widget.feedUrl, episode);
            final progress = PlayerService.instance
                .positionFor(id)
                ?.progressLabel;
            return ListTile(
              title: Text(numberedTitle(episode, withSeason: withSeason)),
              // "23 min left" / "Played"; nothing for new episodes.
              subtitle: progress == null ? null : Text(progress),
              selected: id == currentId,
              trailing: _downloadButton(episode),
              onTap: () => _play(episode),
              onLongPress: () => _showQueueActions(episode),
            );
          },
        );
      },
    );
  }
}
