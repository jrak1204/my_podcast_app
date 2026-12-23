import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/episode_label.dart';
import 'package:podcast_search/podcast_search.dart';

void main() {
  Episode episode(String title, {int? season, int? number}) => Episode(
    guid: title,
    title: title,
    description: '',
    length: 0,
    season: season,
    episode: number,
  );

  test('a numbered episode gets "E1: " before its title', () {
    final e = episode("She's Alive!", season: 1, number: 1);
    expect(numberedTitle(e, withSeason: false), "E1: She's Alive!");
  });

  test('the season shows only when asked', () {
    final e = episode('Title', season: 2, number: 3);
    expect(numberedTitle(e, withSeason: true), 'S2 E3: Title');
    expect(episodeNumberLabel(e, withSeason: false), 'E3');
  });

  test('an episode with a number but no season gets just E', () {
    final e = episode('Title', number: 7);
    expect(numberedTitle(e, withSeason: true), 'E7: Title');
  });

  test('an unnumbered episode keeps its plain title', () {
    final e = episode('Episode 279: "Going Modal!"', season: 1);
    expect(numberedTitle(e, withSeason: true), 'Episode 279: "Going Modal!"');
  });

  test('several seasons only when two different ones appear', () {
    expect(hasSeveralSeasons([episode('a'), episode('b')]), isFalse);
    expect(
      hasSeveralSeasons([
        episode('a', season: 1),
        episode('b', season: 1),
        episode('c'),
      ]),
      isFalse,
    );
    expect(
      hasSeveralSeasons([episode('a', season: 1), episode('b', season: 2)]),
      isTrue,
    );
  });
}
