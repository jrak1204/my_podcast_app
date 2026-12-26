import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/auto_download.dart';
import 'package:podcast_app/shows_store.dart';
import 'package:podcast_search/podcast_search.dart';

void main() {
  const feed = 'https://example.test/feed.xml';

  Episode episode(String guid, int? day, {String? audio}) => Episode(
    guid: guid,
    title: guid,
    description: '',
    length: 0,
    contentUrl: audio ?? 'https://example.test/$guid.mp3',
    publicationDate: day == null ? null : DateTime(2026, 1, day),
  );

  // As a feed lists them: newest first.
  final list = [
    episode('e', 5),
    episode('d', 4),
    episode('c', 3),
    episode('b', 2),
    episode('a', 1),
  ];

  List<String> keep(
    List<Episode> episodes,
    int count, {
    ReleaseOrder order = ReleaseOrder.oldestFirst,
    Set<String> played = const {},
    Set<String> ignored = const {},
  }) => episodesToKeep(
    episodes,
    feedUrl: feed,
    count: count,
    order: order,
    isPlayed: (id) => played.contains(id.substring('$feed|'.length)),
    isIgnored: (id) => ignored.contains(id.substring('$feed|'.length)),
  ).map((e) => e.guid).toList();

  test('ignored episodes are skipped and the next one taken', () {
    expect(keep(list, 3, ignored: {'b'}), ['a', 'c', 'd']);
    expect(keep(list, 2, played: {'a'}, ignored: {'b'}), ['c', 'd']);
  });

  test('oldest first takes the oldest unplayed', () {
    expect(keep(list, 3), ['a', 'b', 'c']);
    expect(keep(list, 3, played: {'a', 'c'}), ['b', 'd', 'e']);
  });

  test('newest first takes the newest unplayed', () {
    expect(keep(list, 2, order: ReleaseOrder.newestFirst), ['e', 'd']);
    expect(keep(list, 2, order: ReleaseOrder.newestFirst, played: {'e'}), [
      'd',
      'c',
    ]);
  });

  test('Off keeps nothing; more than there are keeps them all', () {
    expect(keep(list, 0), isEmpty);
    expect(keep(list, 10), ['a', 'b', 'c', 'd', 'e']);
    expect(keep(list, 10, played: {'a', 'b', 'c', 'd', 'e'}), isEmpty);
  });

  test('skips episodes without audio', () {
    final withSilent = [episode('x', 0, audio: ''), ...list];
    expect(keep(withSilent, 2), ['a', 'b']);
  });

  test('episodes without a date come last, in list order', () {
    final mixed = [episode('p', null), episode('b', 2), episode('q', null)];
    expect(keep(mixed, 3), ['b', 'p', 'q']);
    expect(keep(mixed, 3, order: ReleaseOrder.newestFirst), ['b', 'p', 'q']);
  });

  test('same-day episodes keep list order', () {
    final sameDay = [episode('x', 1), episode('y', 1), episode('z', 1)];
    expect(keep(sameDay, 3), ['x', 'y', 'z']);
    expect(keep(sameDay, 3, order: ReleaseOrder.newestFirst), ['x', 'y', 'z']);
  });
}
