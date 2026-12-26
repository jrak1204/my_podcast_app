import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/episode_search.dart';
import 'package:podcast_app/episode_type.dart';
import 'package:podcast_search/podcast_search.dart';

void main() {
  Episode episode(String title, {int? season, int? number, EpisodeType? type}) {
    final e = Episode(
      guid: title,
      title: title,
      description: 'hidden words',
      length: 0,
      season: season,
      episode: number,
    );
    setEpisodeType(e, type);
    return e;
  }

  final all = [
    episode('Coming soon', season: 1, type: EpisodeType.trailer),
    episode('She’s Alive!', season: 1, number: 1),
    episode('Neon Moss', season: 1, number: 12),
    episode(
      "Dolly's Wildflowers",
      season: 2,
      number: 1,
      type: EpisodeType.bonus,
    ),
    episode('Dolly and the Moss', season: 2, number: 1),
  ];

  List<String> found(String query, {bool withSeason = true}) => [
    for (final e in searchEpisodes(all, query, withSeason: withSeason)) e.title,
  ];

  test('nothing typed, or only spaces, shows everything', () {
    expect(found(''), hasLength(5));
    expect(found('  '), hasLength(5));
  });

  test('part of a title matches, whatever the capitals', () {
    expect(found('DOLL'), ["Dolly's Wildflowers", 'Dolly and the Moss']);
  });

  test('every word has to match, in any order', () {
    expect(found('moss dolly'), ['Dolly and the Moss']);
  });

  test('straight and curly quotes are the same', () {
    expect(found("she's"), ['She’s Alive!']);
    expect(found('dolly’s'), ["Dolly's Wildflowers"]);
  });

  test('a number matches whole', () {
    expect(found('e1'), ['She’s Alive!', 'Dolly and the Moss']);
    expect(found('E12'), ['Neon Moss']);
    expect(found('s2 e1'), ['Dolly and the Moss']);
  });

  test('a season only matches when the rows show it', () {
    expect(found('s2', withSeason: false), isEmpty);
  });

  test('trailer and bonus match, also half typed', () {
    expect(found('bonus'), ["Dolly's Wildflowers"]);
    expect(found('trail'), ['Coming soon']);
  });

  test('descriptions are not searched', () {
    expect(found('hidden'), isEmpty);
  });
}
