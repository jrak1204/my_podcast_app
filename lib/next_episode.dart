import 'package:podcast_search/podcast_search.dart';

import 'downloads_store.dart';

/// The episode to play after [currentId]: the next one down the list that has
/// audio and that you haven't played yet. Null at the end of the list.
Episode? nextEpisode(
  List<Episode> episodes, {
  required String feedUrl,
  required String currentId,
  required bool Function(String episodeId) isPlayed,
}) {
  var passedCurrent = false;
  for (final episode in episodes) {
    final audioUrl = episode.contentUrl ?? '';
    final id = DownloadRecord.idFor(
      feedUrl: feedUrl,
      guid: episode.guid,
      audioUrl: audioUrl,
    );
    if (id == currentId) {
      passedCurrent = true;
    } else if (passedCurrent && audioUrl.isNotEmpty && !isPlayed(id)) {
      return episode;
    }
  }
  return null;
}
