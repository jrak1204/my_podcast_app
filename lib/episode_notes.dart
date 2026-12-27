import 'package:podcast_search/podcast_search.dart';

import 'ad_checker.dart';
import 'download_manager.dart';
import 'episode_facts.dart';
import 'ignored_episodes.dart';
import 'player_service.dart';

/// The small line under an episode's title:
/// "Oct 15, 2019 · 47 min · 23 min left", "... · Played", "... · Ignored", "... · 4 ad breaks".
/// Empty when nothing is known.
String episodeNotes(String feedUrl, Episode episode) {
  final id = DownloadManager.episodeIdFor(feedUrl, episode);
  final position = PlayerService.instance.positionFor(id);
  return [
    ...episodeFacts(episode, realLength: position?.length),
    ?position?.progressLabel,
    if (IgnoredEpisodes.instance.isIgnored(id)) 'Ignored',
    ?adNote(id),
  ].join(' · ');
}
