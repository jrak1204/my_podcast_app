import 'package:flutter/material.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:podcast_search/podcast_search.dart';
import 'package:url_launcher/url_launcher.dart';

import 'download_manager.dart';
import 'episode_description.dart';
import 'episode_label.dart';
import 'episode_notes.dart';
import 'ignored_episodes.dart';
import 'mini_player.dart';
import 'player_service.dart';

/// One episode's page: its title, date, length and description.
class EpisodeDetailsScreen extends StatelessWidget {
  const EpisodeDetailsScreen({
    super.key,
    required this.podcast,
    required this.feedUrl,
    required this.episode,
    this.actions,
  });

  final Podcast podcast;
  final String feedUrl;
  final Episode episode;

  /// The buttons under the title. Rebuilt when a download or the player
  /// changes.
  final List<Widget> Function()? actions;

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
                  if (actions case final actions?)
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
          if (description == null)
            const Text('No description')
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
      bottomNavigationBar: const MiniPlayer(),
    );
  }
}
