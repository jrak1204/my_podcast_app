import 'dart:async';

import 'package:flutter/material.dart';
import 'package:podcast_search/podcast_search.dart';

import 'ad_checker.dart';
import 'auto_download.dart';
import 'download_manager.dart';
import 'downloads_store.dart';
import 'episode_details_screen.dart';
import 'episode_filter.dart';
import 'episode_label.dart';
import 'episode_notes.dart';
import 'episode_order.dart';
import 'episode_search.dart';
import 'ignore_action.dart';
import 'ignored_episodes.dart';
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

  /// The filter chips that are on, and the season picked (null: all).
  Set<EpisodeFilter> _filters = {};
  int? _season;

  /// What's in the search box. Null while you're not searching.
  String? _query;
  final _searchBox = TextEditingController();

  @override
  void initState() {
    super.initState();
    ShowsStore.changes.addListener(_checkIsMine);
    _checkIsMine();
    DownloadManager.instance.fillDetails(
      widget.feedUrl,
      widget.podcast.episodes,
    );
  }

  @override
  void dispose() {
    ShowsStore.changes.removeListener(_checkIsMine);
    _searchBox.dispose();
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
        if (wasMine == null && show != null) {
          _sort = show.listSort;
          _filters = {...show.listFilters};
          _season = show.listSeason;
        }
      });
      // Just added: keep the sort you were browsing with.
      if (wasMine == false && show != null) {
        unawaited(ShowsStore.setListSort(widget.feedUrl, _sort));
        _saveFilters();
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

  /// Turns a filter chip on or off.
  void _toggleFilter(EpisodeFilter filter, bool on) {
    setState(() => on ? _filters.add(filter) : _filters.remove(filter));
    _saveFilters();
  }

  void _pickSeason(int? season) {
    setState(() => _season = season);
    _saveFilters();
  }

  void _clearFilters() {
    setState(() {
      _filters = {};
      _season = null;
    });
    _saveFilters();
  }

  /// Remembers the chips and season, for one of your shows.
  void _saveFilters() {
    if (_isMine != true) return;
    unawaited(
      ShowsStore.setListFilters(
        widget.feedUrl,
        filters: _filters,
        season: _season,
      ).catchError((Object e) {
        debugPrint('Could not save the filters: $e');
      }),
    );
  }

  void _closeSearch() {
    _searchBox.clear();
    setState(() => _query = null);
  }

  /// What the filter chips need to know about an episode.
  EpisodeState _stateOf(Episode episode) {
    final id = DownloadManager.episodeIdFor(widget.feedUrl, episode);
    final position = PlayerService.instance.positionFor(id);
    final played = position?.finished ?? false;
    return EpisodeState(
      played: played,
      started: !played && (position?.position ?? Duration.zero) > Duration.zero,
      downloaded:
          DownloadManager.instance.recordFor(id)?.status ==
          DownloadStatus.downloaded,
    );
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

  /// The menu shown by long-pressing an episode: queue it, read about it, or
  /// ignore it.
  Future<void> _showQueueActions(Episode episode) async {
    final item = QueuedEpisode.from(
      feedUrl: widget.feedUrl,
      podcast: widget.podcast,
      episode: episode,
    );
    final episodeId = DownloadManager.episodeIdFor(widget.feedUrl, episode);
    // No audio, or it's playing now: nothing to queue.
    final queueable =
        item != null && PlayerService.instance.current?.episodeId != episodeId;
    final choice = await showModalBottomSheet<_MenuChoice>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: Text(episode.title)),
            const Divider(height: 1),
            if (queueable) ...[
              ListTile(
                leading: const Icon(Icons.playlist_play),
                title: const Text('Play next'),
                onTap: () => Navigator.of(context).pop(_MenuChoice.playNext),
              ),
              ListTile(
                leading: const Icon(Icons.playlist_add),
                title: const Text('Add to queue'),
                onTap: () => Navigator.of(context).pop(_MenuChoice.addToQueue),
              ),
            ],
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('Details'),
              onTap: () => Navigator.of(context).pop(_MenuChoice.details),
            ),
            ignoreMenuTile(
              episodeId,
              onTap: () => Navigator.of(context).pop(_MenuChoice.ignore),
            ),
            if (canCheckAgain(episodeId))
              checkAgainTile(
                onTap: () => Navigator.of(context).pop(_MenuChoice.checkAds),
              ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    switch (choice) {
      case _MenuChoice.playNext:
        await _addToQueue(episode, QueuePlace.next);
      case _MenuChoice.addToQueue:
        await _addToQueue(episode, QueuePlace.last);
      case _MenuChoice.details:
        _openDetails(episode);
      case _MenuChoice.checkAds:
        await AdChecker.instance.retry(episodeId);
      case _MenuChoice.ignore:
        await toggleIgnore(
          context,
          feedUrl: widget.feedUrl,
          episodeId: episodeId,
          title: numberedTitle(
            episode,
            withSeason: hasSeveralSeasons(widget.podcast.episodes),
          ),
        );
    }
  }

  void _openDetails(Episode episode) {
    final hasAudio = episode.contentUrl?.isNotEmpty ?? false;
    final id = DownloadManager.episodeIdFor(widget.feedUrl, episode);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EpisodeDetailsScreen(
          podcast: widget.podcast,
          feedUrl: widget.feedUrl,
          episode: episode,
          actions: () => [
            if (hasAudio) ...[
              FilledButton.icon(
                onPressed: () => _play(episode),
                icon: const Icon(Icons.play_arrow),
                label: const Text('Play'),
              ),
              // Already playing: nothing to queue.
              if (PlayerService.instance.current?.episodeId != id)
                TextButton.icon(
                  onPressed: () => _addToQueue(episode, QueuePlace.last),
                  icon: const Icon(Icons.playlist_add),
                  label: const Text('Add to queue'),
                ),
              _downloadButton(episode),
            ],
          ],
        ),
      ),
    );
  }

  /// Puts an episode in the queue.
  Future<void> _addToQueue(Episode episode, QueuePlace place) async {
    final item = QueuedEpisode.from(
      feedUrl: widget.feedUrl,
      podcast: widget.podcast,
      episode: episode,
    );
    if (item == null) return;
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
    final all = widget.podcast.episodes;
    final seasons = seasonsOf(all);
    // A saved season the feed no longer has counts as all seasons.
    final season = seasons.length > 1 && seasons.contains(_season)
        ? _season
        : null;
    final sorted = inReleaseOrder(all, _sort);
    final query = _query;
    final screen = Scaffold(
      appBar: AppBar(
        leading: query == null ? null : BackButton(onPressed: _closeSearch),
        title: query == null
            ? Text(widget.podcast.title ?? 'Episodes')
            : TextField(
                controller: _searchBox,
                autofocus: true,
                autocorrect: false,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  hintText: 'Search episodes',
                  border: InputBorder.none,
                ),
                onChanged: (text) => setState(() => _query = text),
              ),
        actions: [
          if (query != null)
            IconButton(
              tooltip: 'Close search',
              icon: const Icon(Icons.close),
              onPressed: _closeSearch,
            )
          else if (all.isNotEmpty)
            IconButton(
              tooltip: 'Search episodes',
              icon: const Icon(Icons.search),
              onPressed: () => setState(() => _query = ''),
            ),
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
          // Searching looks through every episode, so the filters step aside.
          if (_isMine != null && all.isNotEmpty && query == null)
            _filterBar(seasons, season),
          Expanded(
            // Wait for your saved sort and filters, so the list doesn't jump.
            child: _isMine == null
                ? const SizedBox.shrink()
                : all.isEmpty
                ? const Center(child: Text('No episodes found'))
                : ListenableBuilder(
                    // Playing and downloading change what the filters show.
                    listenable: Listenable.merge([
                      DownloadManager.instance,
                      PlayerService.instance,
                    ]),
                    builder: (context, _) {
                      final withSeason = seasons.length > 1;
                      if (query != null) {
                        final found = searchEpisodes(
                          sorted,
                          query,
                          withSeason: withSeason,
                        );
                        return found.isEmpty
                            ? Center(
                                child: Text(
                                  'No episodes match "${query.trim()}"',
                                  textAlign: TextAlign.center,
                                ),
                              )
                            : _episodeList(found, withSeason: withSeason);
                      }
                      final shown = filterEpisodes(
                        sorted,
                        filters: _filters,
                        season: season,
                        stateOf: _stateOf,
                      );
                      return shown.isEmpty
                          ? _noMatches()
                          : _episodeList(shown, withSeason: withSeason);
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: const MiniPlayer(),
    );
    // The phone's back button closes the search before it leaves the show.
    return PopScope(
      canPop: query == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _closeSearch();
      },
      child: screen,
    );
  }

  /// The filter chips, and the season picker for shows with several seasons.
  Widget _filterBar(List<int> seasons, int? season) => Align(
    alignment: Alignment.centerLeft,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      // Wraps onto a second line when the season picker doesn't fit.
      child: Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final filter in EpisodeFilter.values)
            FilterChip(
              label: Text(filter.label),
              selected: _filters.contains(filter),
              onSelected: (on) => _toggleFilter(filter, on),
            ),
          if (seasons.length > 1)
            DropdownButton<int?>(
              value: season,
              onChanged: _pickSeason,
              items: [
                const DropdownMenuItem(value: null, child: Text('All seasons')),
                for (final s in seasons)
                  DropdownMenuItem(value: s, child: Text('Season $s')),
              ],
            ),
        ],
      ),
    ),
  );

  Widget _noMatches() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('No episodes match these filters'),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _clearFilters,
          child: const Text('Clear filters'),
        ),
      ],
    ),
  );

  Widget _episodeList(List<Episode> episodes, {required bool withSeason}) {
    // Rebuilds the list whenever a download starts, moves or finishes.
    return ListenableBuilder(
      listenable: Listenable.merge([
        AdChecker.instance,
        DownloadManager.instance,
        PlayerService.instance,
        IgnoredEpisodes.instance,
      ]),
      builder: (context, _) {
        final currentId = PlayerService.instance.current?.episodeId;
        return ListView.separated(
          // Each search starts at the top, and closing it brings the list back
          // to where you were.
          key: PageStorageKey('episodes ${_query?.trim() ?? '(all)'}'),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          itemCount: episodes.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final episode = episodes[index];
            final id = DownloadManager.episodeIdFor(widget.feedUrl, episode);
            final notes = episodeNotes(widget.feedUrl, episode);
            return ListTile(
              title: Text(numberedTitle(episode, withSeason: withSeason)),
              subtitle: notes.isEmpty ? null : Text(notes),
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

/// What you can pick from an episode's long-press menu.
enum _MenuChoice { playNext, addToQueue, details, ignore, checkAds }
