import 'package:podcast_search/podcast_search.dart';

/// The chips above a show's episode list. Several can be on at once; an
/// episode is shown only if it matches every one.
enum EpisodeFilter {
  unplayed('unplayed', 'Unplayed'),
  inProgress('in_progress', 'In progress'),
  downloaded('downloaded', 'Downloaded');

  const EpisodeFilter(this.saved, this.label);

  /// How it is written in the database.
  final String saved;
  final String label;

  /// Filters saved as a comma list; unknown names are dropped.
  static Set<EpisodeFilter> parseAll(Object? value) {
    if (value is! String) return {};
    final names = value.split(',');
    return {
      for (final filter in values)
        if (names.contains(filter.saved)) filter,
    };
  }

  /// The comma list to save, in a fixed order.
  static String saveAll(Set<EpisodeFilter> filters) => [
    for (final filter in values)
      if (filters.contains(filter)) filter.saved,
  ].join(',');
}

/// What the filters need to know about one episode.
class EpisodeState {
  const EpisodeState({
    required this.played,
    required this.started,
    required this.downloaded,
  });

  final bool played;

  /// Started and not finished.
  final bool started;
  final bool downloaded;
}

/// The episodes that match every filter in [filters] and, when [season] is
/// set, belong to that season. List order is kept.
List<Episode> filterEpisodes(
  Iterable<Episode> episodes, {
  required Set<EpisodeFilter> filters,
  required int? season,
  required EpisodeState Function(Episode episode) stateOf,
}) => [
  for (final episode in episodes)
    if ((season == null || episode.season == season) &&
        _matches(stateOf(episode), filters))
      episode,
];

bool _matches(EpisodeState state, Set<EpisodeFilter> filters) => filters.every(
  (filter) => switch (filter) {
    EpisodeFilter.unplayed => !state.played,
    EpisodeFilter.inProgress => state.started && !state.played,
    EpisodeFilter.downloaded => state.downloaded,
  },
);

/// The seasons a show has, lowest first.
List<int> seasonsOf(Iterable<Episode> episodes) =>
    (episodes.map((e) => e.season).whereType<int>().toSet().toList()..sort());
