import 'package:flutter/material.dart';
import 'package:podcast_search/podcast_search.dart';

import 'episodes_screen.dart';
import 'mini_player.dart';
import 'network.dart';
import 'podcast_directory.dart';
import 'shows_store.dart';

/// Find a podcast by name, or open one by its feed address.
class AddPodcastScreen extends StatefulWidget {
  const AddPodcastScreen({super.key, this.search = searchDirectory});

  /// How to search; tests pass their own.
  final Future<List<FoundShow>> Function(String name) search;

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const AddPodcastScreen());

  @override
  State<AddPodcastScreen> createState() => _AddPodcastScreenState();
}

class _AddPodcastScreenState extends State<AddPodcastScreen> {
  List<FoundShow> _results = [];

  /// Shown in place of results: "No podcasts found" or what went wrong.
  String? _message;
  bool _searching = false;

  /// True while a tapped result or a feed address is loading.
  bool _opening = false;

  void _onSubmitted(String input) {
    final text = input.trim();
    if (text.isEmpty || _searching || _opening) return;
    if (isFeedAddress(text)) {
      _openFeed(text);
    } else {
      _search(text);
    }
  }

  Future<void> _search(String name) async {
    setState(() {
      _searching = true;
      _results = [];
      _message = null;
    });
    var results = <FoundShow>[];
    String? message;
    try {
      results = await widget.search(name);
      if (results.isEmpty) message = 'No podcasts found';
    } on DirectorySearchException catch (e) {
      message = e.message;
    }
    if (!mounted) return;
    setState(() {
      _searching = false;
      _results = results;
      _message = message;
    });
  }

  Future<void> _openFeed(String feedUrl) async {
    setState(() => _opening = true);
    try {
      final podcast = await Feed.loadFeed(url: feedUrl);
      // Left the screen while it was loading: don't add or open anything.
      if (!mounted) return;
      await ShowsStore.save(
        Show(
          feedUrl: feedUrl,
          title: podcast.title ?? feedUrl,
          artworkUrl: podcast.image,
        ),
      );
      if (!mounted) return;
      setState(() => _opening = false);
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => EpisodesScreen(podcast: podcast, feedUrl: feedUrl),
        ),
      );
    } catch (e) {
      debugPrint('Feed load failed: $e');
      final online = await hasNetwork();
      if (!mounted) return;
      setState(() => _opening = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              online ? 'Could not load that feed' : 'No internet connection',
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add podcast')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              autofocus: true,
              autocorrect: false,
              textInputAction: TextInputAction.search,
              onSubmitted: _onSubmitted,
              decoration: const InputDecoration(
                labelText: 'Podcast name or feed address',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
          ),
          // Keeps its space, so the results don't jump when it appears.
          SizedBox(
            height: 4,
            child: _opening ? const LinearProgressIndicator() : null,
          ),
          Expanded(child: _body()),
        ],
      ),
      bottomNavigationBar: const MiniPlayer(),
    );
  }

  Widget _body() {
    if (_searching) return const Center(child: CircularProgressIndicator());
    final message = _message;
    if (message != null) return Center(child: Text(message));
    return ListView.separated(
      itemCount: _results.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final show = _results[index];
        final publisher = show.publisher;
        return ListTile(
          title: Text(show.title),
          subtitle: publisher == null ? null : Text(publisher),
          onTap: _opening ? null : () => _openFeed(show.feedUrl),
        );
      },
    );
  }
}
