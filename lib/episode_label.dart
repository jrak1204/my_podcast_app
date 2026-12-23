import 'package:podcast_search/podcast_search.dart';

/// Whether a show's episodes span more than one season, so rows need the
/// season as well as the episode number.
bool hasSeveralSeasons(Iterable<Episode> episodes) =>
    episodes.map((e) => e.season).whereType<int>().toSet().length > 1;

/// "E3", or "S2 E3" when [withSeason] and the episode has a season. Null when
/// the feed doesn't number the episode: numbers are never guessed from titles.
String? episodeNumberLabel(Episode episode, {required bool withSeason}) {
  final number = episode.episode;
  if (number == null) return null;
  final season = episode.season;
  return withSeason && season != null ? 'S$season E$number' : 'E$number';
}

/// The title as a list row shows it: "E3: Title", or just the title.
String numberedTitle(Episode episode, {required bool withSeason}) {
  final label = episodeNumberLabel(episode, withSeason: withSeason);
  return label == null ? episode.title : '$label: ${episode.title}';
}
