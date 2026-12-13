import 'package:flutter/material.dart';
import 'package:podcast_search/podcast_search.dart';

import 'add_podcast_screen.dart';
import 'download_manager.dart';
import 'episodes_screen.dart';
import 'mini_player.dart';
import 'show_artwork.dart';
import 'shows_store.dart';

/// Your shows, A to Z.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _opening = false;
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

  void _openEpisodes(Podcast podcast, String feedUrl) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EpisodesScreen(podcast: podcast, feedUrl: feedUrl),
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _onOpenShow(Show show) async {
    setState(() => _opening = true);
    try {
      final podcast = await Feed.loadFeed(url: show.feedUrl);
      await ShowsStore.refresh(Show.fromPodcast(podcast, show.feedUrl));
      if (!mounted) return;
      setState(() => _opening = false);
      _openEpisodes(podcast, show.feedUrl);
    } catch (e) {
      debugPrint('Show load failed: $e');
      // Offline fallback: show this show's downloaded episodes instead.
      final offline = await DownloadManager.instance.offlinePodcast(show);
      if (!mounted) return;
      setState(() => _opening = false);
      if (offline != null) {
        _openEpisodes(offline, show.feedUrl);
        _showMessage("Couldn't load the feed. Showing downloads.");
      } else {
        _showMessage('Could not load that feed');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Podcasts'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: SizedBox(
            height: 4,
            child: _opening ? const LinearProgressIndicator() : null,
          ),
        ),
      ),
      body: _shows.isEmpty
          ? const Center(
              child: Text(
                'No podcasts yet\nPress + to find one',
                textAlign: TextAlign.center,
              ),
            )
          : ListView.separated(
              // Room at the end so the + button never covers the last show.
              padding: const EdgeInsets.only(bottom: 88),
              itemCount: _shows.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final show = _shows[index];
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  leading: ShowArtwork(url: show.artworkUrl, size: 56),
                  title: Text(show.title),
                  onTap: _opening ? null : () => _onOpenShow(show),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add podcast',
        onPressed: () => Navigator.of(context).push(AddPodcastScreen.route()),
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: const MiniPlayer(),
    );
  }
}
