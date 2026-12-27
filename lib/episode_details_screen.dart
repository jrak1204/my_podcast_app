import 'package:flutter/material.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:podcast_search/podcast_search.dart';
import 'package:url_launcher/url_launcher.dart';

import 'ad_checker.dart';
import 'download_manager.dart';
import 'episode_description.dart';
import 'episode_label.dart';
import 'episode_notes.dart';
import 'feed_loader.dart';
import 'ignored_episodes.dart';
import 'mini_player.dart';
import 'network.dart';
import 'player_service.dart';

/// One episode's page: its title, date, length and description.
///
/// If [episode] comes without a description (from the queue, or an older
/// download), the page looks it up itself.
class EpisodeDetailsScreen extends StatefulWidget {
  const EpisodeDetailsScreen({
    super.key,
    required this.podcast,
    required this.feedUrl,
    required this.episode,
    this.actions,
    this.showMiniPlayer = true,
    this.load = loadFeed,
  });

  final Podcast podcast;
  final String feedUrl;
  final Episode episode;

  /// The buttons under the title. Rebuilt when a download or the player
  /// changes.
  final List<Widget> Function()? actions;

  /// Off when opened from the full player, which is that episode already.
  final bool showMiniPlayer;

  /// How to load a feed; tests pass their own.
  final Future<Podcast> Function(String feedUrl) load;

  @override
  State<EpisodeDetailsScreen> createState() => _EpisodeDetailsScreenState();
}

class _EpisodeDetailsScreenState extends State<EpisodeDetailsScreen> {
  late Podcast _podcast = widget.podcast;
  late Episode _episode = widget.episode;

  /// True while looking up a missing description.
  bool _loading = false;

  /// Shown when there is no description.
  String _message = 'No description';

  @override
  void initState() {
    super.initState();
    if (descriptionOf(_episode) == null) _findDescription();
  }

  /// Looks in the downloads first, then in the show's feed.
  Future<void> _findDescription() async {
    final feedUrl = widget.feedUrl;
    final id = DownloadManager.episodeIdFor(feedUrl, _episode);
    final record = DownloadManager.instance.recordFor(id);
    if (record?.description != null) {
      _episode = DownloadManager.episodeFromRecord(record!);
      return;
    }
    _loading = true;
    try {
      final podcast = await widget.load(feedUrl);
      final found = podcast.episodes
          .where((e) => DownloadManager.episodeIdFor(feedUrl, e) == id)
          .firstOrNull;
      if (found != null) {
        _podcast = podcast;
        _episode = found;
      }
    } catch (e) {
      debugPrint('Could not load the description: $e');
      _message = await hasNetwork()
          ? "Couldn't load the description. Try again later."
          : 'Connect to the internet to see the description.';
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _openLink(BuildContext context, String link) async {
    final uri = linkToOpen(link);
    if (uri == null) return;
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Could not open $uri: $e');
    }
    if (opened || !context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Could not open that link')));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final feedUrl = widget.feedUrl;
    final podcast = _podcast;
    final episode = _episode;
    final description = descriptionOf(episode);
    return Scaffold(
      appBar: AppBar(title: const Text('Details')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            numberedTitle(
              episode,
              withSeason: hasSeveralSeasons(podcast.episodes),
            ),
            style: text.headlineSmall,
          ),
          const SizedBox(height: 4),
          Text(podcast.title ?? feedUrl, style: text.titleMedium),
          ListenableBuilder(
            listenable: Listenable.merge([
              AdChecker.instance,
              DownloadManager.instance,
              PlayerService.instance,
              IgnoredEpisodes.instance,
            ]),
            builder: (context, _) {
              final notes = episodeNotes(feedUrl, episode);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (notes.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(notes, style: text.bodyMedium),
                    ),
                  if (widget.actions case final actions?)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: actions(),
                      ),
                    ),
                ],
              );
            },
          ),
          const Divider(height: 32),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (description == null)
            Text(_message)
          else
            HtmlWidget(
              asHtml(description),
              textStyle: text.bodyLarge,
              onTapUrl: (link) async {
                await _openLink(context, link);
                return true;
              },
            ),
        ],
      ),
      bottomNavigationBar: widget.showMiniPlayer ? const MiniPlayer() : null,
    );
  }
}
