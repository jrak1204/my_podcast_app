import 'package:flutter/material.dart';
import 'package:podcast_search/podcast_search.dart';
import 'dart:io';

import 'download_manager.dart';
import 'downloads_store.dart';
import 'mini_player.dart';
import 'player_service.dart';
import 'shows_store.dart';

/// Lets code outside a screen (like the download manager) show a bottom
/// message on whichever screen is open.
final messengerKey = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Background playback: keeps audio going when the app is in the
  // background and shows controls in the notification and lock screen.
  await PlayerService.instance.init();
  DownloadManager.instance.onFailure = (message) {
    messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  };
  try {
    await DownloadManager.instance.init();
  } catch (e) {
    debugPrint('Downloads could not start: $e');
  }
  runApp(const PodcastApp());
}

class PodcastApp extends StatelessWidget {
  const PodcastApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Podcast App',
      scaffoldMessengerKey: messengerKey,
      theme: ThemeData(colorSchemeSeed: Colors.deepPurple, useMaterial3: true),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _controller = TextEditingController();
  String? _errorText;
  bool _loading = false;
  List<Show> _shows = [];

  @override
  void initState() {
    super.initState();
    ShowsStore.changes.addListener(_refreshShows);
    _refreshShows();
  }

  @override
  void dispose() {
    ShowsStore.changes.removeListener(_refreshShows);
    _controller.dispose();
    super.dispose();
  }

  Future<void> _refreshShows() async {
    try {
      final shows = await ShowsStore.all();
      if (!mounted) return;
      setState(() => _shows = shows);
    } catch (e) {
      debugPrint('Could not read your shows: $e');
    }
  }

  bool _isValidAddress(String text) {
    final uri = Uri.tryParse(text);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  void _openEpisodes(Podcast podcast, String feedUrl) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EpisodesScreen(podcast: podcast, feedUrl: feedUrl),
      ),
    );
  }

  Future<bool> _hasNetwork() async {
    try {
      final result = await InternetAddress.lookup('example.com')
          .timeout(const Duration(seconds: 5));
      return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<void> _onAdd() async {
    final text = _controller.text.trim();
    if (!_isValidAddress(text)) {
      setState(() => _errorText =
          'Enter a feed address starting with http:// or https://');
      return;
    }

    setState(() {
      _errorText = null;
      _loading = true;
    });

    try {
      final podcast = await Feed.loadFeed(url: text);
      await ShowsStore.save(
        Show(
          feedUrl: text,
          title: podcast.title ?? text,
          artworkUrl: podcast.image,
        ),
      );
      if (!mounted) return;
      _controller.clear();
      setState(() {
        _loading = false;
      });
      _openEpisodes(podcast, text);
    } catch (e) {
      debugPrint('Feed load failed: $e');
      final online = await _hasNetwork();
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorText = online ? 'Could not load that feed' : null;
      });
      if (!online) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('No internet connection')),
          );
      }
    }
  }

  Future<void> _onOpenShow(Show show) async {
    setState(() => _loading = true);
    try {
      final podcast = await Feed.loadFeed(url: show.feedUrl);
      if (!mounted) return;
      setState(() => _loading = false);
      _openEpisodes(podcast, show.feedUrl);
    } catch (e) {
      debugPrint('Show load failed: $e');
      // Offline fallback: show this show's downloaded episodes instead.
      final offline = await DownloadManager.instance
          .offlinePodcast(show.feedUrl, show.title);
      if (!mounted) return;
      setState(() => _loading = false);
      if (offline != null) {
        _openEpisodes(offline, show.feedUrl);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text("Couldn't load the feed. Showing downloads."),
            ),
          );
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Could not load that feed')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Podcasts')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _controller,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: 'Podcast feed address',
                errorText: _errorText,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _loading ? null : _onAdd,
              child: _loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Add'),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _shows.isEmpty
                  ? const Center(child: Text('No podcasts yet'))
                  : ListView.separated(
                      itemCount: _shows.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final show = _shows[index];
                        return ListTile(
                          title: Text(show.title),
                          subtitle: Text(
                            show.feedUrl,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: _loading ? null : () => _onOpenShow(show),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const MiniPlayer(),
    );
  }
}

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
      );
    } catch (e) {
      debugPrint('Playback failed: $e');
      if (!mounted) return;
      _showMessage('Could not play that episode');
    }
  }

  Future<void> _startDownload(Episode episode) async {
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
    final episodes = widget.podcast.episodes;
    return Scaffold(
      appBar: AppBar(title: Text(widget.podcast.title ?? 'Episodes')),
      body: episodes.isEmpty
          ? const Center(child: Text('No episodes found'))
          // Rebuilds the list whenever a download starts, moves or finishes.
          : ListenableBuilder(
              listenable: Listenable.merge(
                [DownloadManager.instance, PlayerService.instance],
              ),
              builder: (context, _) {
                final currentId = PlayerService.instance.current?.episodeId;
                return ListView.separated(
                  itemCount: episodes.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final episode = episodes[index];
                    final id =
                        DownloadManager.episodeIdFor(widget.feedUrl, episode);
                    final progress =
                        PlayerService.instance.positionFor(id)?.progressLabel;
                    return ListTile(
                      title: Text(episode.title ?? 'Untitled episode'),
                      // "23 min left" / "Played"; nothing for new episodes.
                      subtitle: progress == null ? null : Text(progress),
                      selected: id == currentId,
                      trailing: _downloadButton(episode),
                      onTap: () => _play(episode),
                    );
                  },
                );
              },
            ),
      bottomNavigationBar: const MiniPlayer(),
    );
  }
}