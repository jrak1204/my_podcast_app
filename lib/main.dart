import 'package:flutter/material.dart';
import 'package:podcast_search/podcast_search.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

import 'download_manager.dart';
import 'downloads_store.dart';

/// Lets code outside a screen (like the download manager) show a bottom
/// message on whichever screen is open.
final messengerKey = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Background playback: keeps audio going when the app is in the
  // background and shows controls in the notification and lock screen.
  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.example.podcast_app.playback',
    androidNotificationChannelName: 'Playback',
    rewindInterval: const Duration(seconds: 15),
    fastForwardInterval: const Duration(seconds: 30),
  );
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

class SavedFeed {
  const SavedFeed({required this.url, required this.title});

  final String url;
  final String title;

  Map<String, dynamic> toJson() => {'url': url, 'title': title};

  factory SavedFeed.fromJson(Map<String, dynamic> json) =>
      SavedFeed(url: json['url'] as String, title: json['title'] as String);
}

class FeedStore {
  static const _maxFeeds = 10;

  static const _fileName = 'saved_feeds.json';

  // Lives in the documents folder (permanent). Before 0.1 it lived in the
  // temporary folder, which Android may clear; an old list there is moved
  // over the first time.
  static Future<File> _file() async {
    final docs = await getApplicationDocumentsDirectory();
    final file = File('${docs.path}/$_fileName');
    if (!await file.exists()) {
      try {
        final old =
            File('${(await getTemporaryDirectory()).path}/$_fileName');
        if (await old.exists()) {
          await old.copy(file.path);
          await old.delete();
        }
      } catch (e) {
        debugPrint('Could not move old saved feeds: $e');
      }
    }
    return file;
  }

  // A missing or unreadable file means an empty list, silently.
  static Future<List<SavedFeed>> load() async {
    try {
      final file = await _file();
      if (!await file.exists()) return [];
      final data = jsonDecode(await file.readAsString()) as List<dynamic>;
      return data
          .map((e) => SavedFeed.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('Could not read saved feeds: $e');
      return [];
    }
  }

  // Newest first, no duplicates, oldest dropped past the limit.
  static Future<List<SavedFeed>> add(SavedFeed feed) async {
    final feeds = await load();
    feeds.removeWhere((f) => f.url == feed.url);
    feeds.insert(0, feed);
    if (feeds.length > _maxFeeds) {
      feeds.removeRange(_maxFeeds, feeds.length);
    }
    try {
      final file = await _file();
      await file.writeAsString(jsonEncode(feeds.map((f) => f.toJson()).toList()));
    } catch (e) {
      debugPrint('Could not write saved feeds: $e');
    }
    return feeds;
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
  List<SavedFeed> _saved = [];

  @override
  void initState() {
    super.initState();
    _refreshSaved();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _refreshSaved() async {
    final feeds = await FeedStore.load();
    if (!mounted) return;
    setState(() => _saved = feeds);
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
      final saved = await FeedStore.add(
        SavedFeed(url: text, title: podcast.title ?? text),
      );
      if (!mounted) return;
      _controller.clear();
      setState(() {
        _loading = false;
        _saved = saved;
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

  Future<void> _onOpenSaved(SavedFeed feed) async {
    setState(() => _loading = true);
    try {
      final podcast = await Feed.loadFeed(url: feed.url);
      if (!mounted) return;
      setState(() => _loading = false);
      _openEpisodes(podcast, feed.url);
    } catch (e) {
      debugPrint('Saved feed load failed: $e');
      // Offline fallback: show this show's downloaded episodes instead.
      final offline = await DownloadManager.instance
          .offlinePodcast(feed.url, feed.title);
      if (!mounted) return;
      setState(() => _loading = false);
      if (offline != null) {
        _openEpisodes(offline, feed.url);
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
              child: _saved.isEmpty
                  ? const Center(child: Text('No saved podcasts yet'))
                  : ListView.separated(
                      itemCount: _saved.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final feed = _saved[index];
                        return ListTile(
                          title: Text(feed.title),
                          subtitle: Text(
                            feed.url,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: _loading ? null : () => _onOpenSaved(feed),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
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
  final _player = AudioPlayer();
  String? _currentTitle;
  String? _currentUrl;

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// The show's artwork address, if the feed has a usable one.
  Uri? _artUri() {
    final image = widget.podcast.image;
    if (image == null || image.isEmpty) return null;
    final uri = Uri.tryParse(image);
    return (uri != null && uri.hasScheme) ? uri : null;
  }

  Future<void> _play(Episode episode) async {
    final url = episode.contentUrl;
    if (url == null || url.isEmpty) {
      _showMessage('This episode has no audio');
      return;
    }
    setState(() {
      _currentTitle = episode.title ?? 'Untitled episode';
      _currentUrl = url;
    });
    try {
      // Play the saved file if there is one, otherwise stream as in v0.
      final id = DownloadManager.episodeIdFor(widget.feedUrl, episode);
      final localPath = await DownloadManager.instance.localFileFor(id);
      // What the notification and lock screen show for this episode.
      final mediaItem = MediaItem(
        id: id,
        title: episode.title,
        album: widget.podcast.title,
        artUri: _artUri(),
      );
      if (localPath != null) {
        await _player.setFilePath(localPath, tag: mediaItem);
      } else {
        await _player.setUrl(url, tag: mediaItem);
      }
      _player.play();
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
    if (episode.contentUrl == _currentUrl) {
      await _player.stop();
      if (!mounted) return;
      setState(() {
        _currentTitle = null;
        _currentUrl = null;
      });
    }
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

  Widget _playPauseButton() {
    return StreamBuilder<PlayerState>(
      stream: _player.playerStateStream,
      builder: (context, snapshot) {
        final state = snapshot.data;
        final processing = state?.processingState;
        final playing = state?.playing ?? false;

        if (processing == ProcessingState.loading ||
            processing == ProcessingState.buffering) {
          return const Padding(
            padding: EdgeInsets.all(12),
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        }
        if (processing == ProcessingState.completed) {
          return IconButton(
            icon: const Icon(Icons.replay),
            onPressed: () async {
              await _player.seek(Duration.zero);
              _player.play();
            },
          );
        }
        return IconButton(
          icon: Icon(playing ? Icons.pause : Icons.play_arrow),
          onPressed: playing ? _player.pause : _player.play,
        );
      },
    );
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
              listenable: DownloadManager.instance,
              builder: (context, _) => ListView.separated(
                itemCount: episodes.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final episode = episodes[index];
                  return ListTile(
                    title: Text(episode.title ?? 'Untitled episode'),
                    selected: episode.contentUrl == _currentUrl,
                    trailing: _downloadButton(episode),
                    onTap: () => _play(episode),
                  );
                },
              ),
            ),
      bottomNavigationBar: _currentTitle == null
          ? null
          : Material(
              elevation: 8,
              color: Theme.of(context).colorScheme.secondaryContainer,
              child: SafeArea(
                child: SizedBox(
                  height: 64,
                  child: Row(
                    children: [
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          _currentTitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      _playPauseButton(),
                      const SizedBox(width: 8),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}