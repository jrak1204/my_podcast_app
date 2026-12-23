import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/episode_order.dart';
import 'package:podcast_app/next_episode.dart';
import 'package:podcast_app/shows_store.dart';
import 'package:podcast_search/podcast_search.dart';

void main() {
  const feed = 'https://example.test/feed.xml';

  Episode episode(String guid, int? day) => Episode(
    guid: guid,
    title: guid,
    description: '',
    length: 0,
    contentUrl: 'https://example.test/$guid.mp3',
    publicationDate: day == null ? null : DateTime(2026, 1, day),
  );

  // As a feed lists them: newest first, with one undated episode.
  final feedOrder = [
    episode('c', 3),
    episode('b', 2),
    episode('x', null),
    episode('a', 1),
  ];

  List<String> guids(List<Episode> list) => list.map((e) => e.guid).toList();

  test('oldest first and newest first, undated last', () {
    expect(guids(inReleaseOrder(feedOrder, ReleaseOrder.oldestFirst)), [
      'a',
      'b',
      'c',
      'x',
    ]);
    expect(guids(inReleaseOrder(feedOrder, ReleaseOrder.newestFirst)), [
      'c',
      'b',
      'a',
      'x',
    ]);
  });

  String? next(
    ReleaseOrder order,
    String current, [
    Set<String> played = const {},
  ]) => nextEpisode(
    inReleaseOrder(feedOrder, order),
    feedUrl: feed,
    currentId: '$feed|$current',
    isPlayed: (id) => played.contains(id.substring('$feed|'.length)),
  )?.guid;

  test('play next goes the way the list is sorted', () {
    expect(next(ReleaseOrder.oldestFirst, 'a'), 'b');
    expect(next(ReleaseOrder.oldestFirst, 'a', {'b'}), 'c');
    expect(next(ReleaseOrder.newestFirst, 'c'), 'b');
    expect(next(ReleaseOrder.newestFirst, 'b'), 'a');
  });
}
