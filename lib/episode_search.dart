import 'package:podcast_search/podcast_search.dart';

import 'episode_label.dart';
import 'episode_type.dart';

/// The [episodes] matching what you typed. Every word has to match, in any
/// order; list order is kept. Nothing typed matches everything.
List<Episode> searchEpisodes(
  Iterable<Episode> episodes,
  String query, {
  required bool withSeason,
}) {
  final words = _simplify(query).split(' ').where((w) => w.isNotEmpty).toList();
  return [
    for (final episode in episodes)
      if (_matches(episode, words, withSeason: withSeason)) episode,
  ];
}

bool _matches(Episode episode, List<String> words, {required bool withSeason}) {
  final title = _simplify(episode.title);
  final label = _simplify(episodeLabel(episode, withSeason: withSeason) ?? '');
  // Numbers have to match whole, so "e1" doesn't bring up E12. "Trailer" and
  // "Bonus" match while you're still typing them.
  final isExtra = episodeTypeOf(episode) != null;
  final numbers = isExtra ? const <String>[] : label.split(' ');
  return words.every(
    (word) =>
        title.contains(word) ||
        numbers.contains(word) ||
        (isExtra && label.startsWith(word)),
  );
}

/// Small letters, straight quotes and single spaces, so those differences
/// don't matter.
String _simplify(String text) => text
    .toLowerCase()
    .replaceAll(RegExp('[‘’]'), "'")
    .replaceAll(RegExp('[“”]'), '"')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();
