// Runs on the emulator (real SQLite), not on the PC:
//   flutter test integration_test/up_next_test.dart -d emulator-5554
// Note: this reinstalls the app, which wipes its data.
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:podcast_app/up_next.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  QueuedEpisode item(String id, {DateTime? published}) => QueuedEpisode(
    episodeId: 'https://example.test/feed|$id',
    feedUrl: 'https://example.test/feed',
    showTitle: 'Show',
    artworkUrl: id == 'a' ? 'https://example.test/art.png' : null,
    episodeTitle: 'Episode $id',
    guid: id,
    audioUrl: 'https://example.test/$id.mp3',
    publishedAt: published,
  );

  final upNext = UpNext.instance;

  setUp(() => QueueStore.saveAll(const []));
  tearDown(() => QueueStore.saveAll(const []));

  test('the queue is saved in order and read back whole', () async {
    final date = DateTime(2026, 3, 1, 12);
    await upNext.load();
    expect(upNext.items, isEmpty);
    await upNext.add(item('a', published: date), QueuePlace.last);
    await upNext.add(item('b'), QueuePlace.last);
    await upNext.add(item('c'), QueuePlace.next);
    await upNext.add(item('a', published: date), QueuePlace.last);

    await upNext.load();
    expect(upNext.items.map((q) => q.guid), ['c', 'b', 'a']);
    final a = upNext.items.last;
    expect(a.artworkUrl, 'https://example.test/art.png');
    expect(a.publishedAt, date);
    expect(a.showTitle, 'Show');
    expect(upNext.items.first.artworkUrl, isNull);
  });

  test('removing takes one episode out', () async {
    await upNext.load();
    await upNext.add(item('a'), QueuePlace.last);
    await upNext.add(item('b'), QueuePlace.last);
    await upNext.remove(item('a').episodeId);
    await upNext.load();
    expect(upNext.items.map((q) => q.guid), ['b']);
  });

  test('reorder, removing a show and clearing are saved', () async {
    QueuedEpisode other(String id) => QueuedEpisode(
      episodeId: 'https://example.test/other|$id',
      feedUrl: 'https://example.test/other',
      showTitle: 'Other',
      episodeTitle: 'Other $id',
      guid: id,
      audioUrl: 'https://example.test/o$id.mp3',
    );
    await upNext.load();
    await upNext.add(item('a'), QueuePlace.last);
    await upNext.add(other('x'), QueuePlace.last);
    await upNext.add(item('b'), QueuePlace.last);
    await upNext.move(2, 0);
    await upNext.load();
    expect(upNext.items.map((q) => q.guid), ['b', 'a', 'x']);

    await upNext.removeShow('https://example.test/feed');
    await upNext.load();
    expect(upNext.items.map((q) => q.guid), ['x']);

    await upNext.clear();
    await upNext.load();
    expect(upNext.items, isEmpty);
  });
}
