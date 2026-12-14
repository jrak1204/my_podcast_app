import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/next_episode.dart';
import 'package:podcast_search/podcast_search.dart';

void main() {
  const feed = 'https://example.test/feed.xml';

  Episode episode(String guid, {String? audio}) => Episode(
    guid: guid,
    title: guid,
    description: '',
    length: 0,
    contentUrl: audio ?? 'https://example.test/$guid.mp3',
  );

  String? next(
    List<Episode> list,
    String current, [
    Set<String> played = const {},
  ]) => nextEpisode(
    list,
    feedUrl: feed,
    currentId: '$feed|$current',
    isPlayed: (id) => played.contains(id),
  )?.guid;

  final list = [episode('a'), episode('b'), episode('c'), episode('d')];

  test('goes one down the list', () {
    expect(next(list, 'a'), 'b');
    expect(next(list, 'c'), 'd');
  });

  test('passes over played episodes and ones without audio', () {
    expect(next(list, 'a', {'$feed|b', '$feed|c'}), 'd');
    expect(next([episode('a'), episode('b', audio: ''), episode('c')], 'a'), 'c');
  });

  test('nothing at the end, or when the rest is played', () {
    expect(next(list, 'd'), isNull);
    expect(next(list, 'c', {'$feed|d'}), isNull);
    // Unplayed episodes higher up the list don't count.
    expect(next(list, 'd', {'$feed|b'}), isNull);
  });

  test('nothing when the episode is no longer in the list', () {
    expect(next(list, 'gone'), isNull);
  });
}
