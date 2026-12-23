// Runs on the emulator (real SQLite), not on the PC:
//   flutter test integration_test/shows_store_test.dart -d emulator-5554
// Note: this reinstalls the app, which wipes its data.
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:podcast_app/shows_store.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const prefix = 'https://example.test/show-';

  Future<List<Show>> testShows() async => (await ShowsStore.all())
      .where((s) => s.feedUrl.startsWith(prefix))
      .toList();

  tearDown(() async {
    for (final show in await testShows()) {
      await ShowsStore.delete(show.feedUrl);
    }
  });

  test('save, find and delete a show', () async {
    const url = '${prefix}a';
    expect(await ShowsStore.find(url), isNull);
    await ShowsStore.save(
      const Show(feedUrl: url, title: 'A', artworkUrl: '$url.jpg'),
    );
    final found = await ShowsStore.find(url);
    expect(found?.title, 'A');
    expect(found?.artworkUrl, '$url.jpg');
    await ShowsStore.delete(url);
    expect(await ShowsStore.find(url), isNull);
  });

  test('saving again updates the one row', () async {
    const url = '${prefix}a';
    await ShowsStore.save(const Show(feedUrl: url, title: 'Old'));
    await ShowsStore.save(const Show(feedUrl: url, title: 'New'));
    expect((await testShows()).map((s) => s.title), ['New']);
  });

  test('refresh updates a show you have, and never adds one', () async {
    const url = '${prefix}a';
    await ShowsStore.refresh(const Show(feedUrl: url, title: 'A'));
    expect(await ShowsStore.find(url), isNull);

    await ShowsStore.save(
      const Show(feedUrl: url, title: 'Old', artworkUrl: '$url.jpg'),
    );
    // No artwork this time: the known artwork is kept.
    await ShowsStore.refresh(const Show(feedUrl: url, title: 'New'));
    final found = await ShowsStore.find(url);
    expect(found?.title, 'New');
    expect(found?.artworkUrl, '$url.jpg');
  });

  test('lists A to Z ignoring case, and keeps more than 10', () async {
    for (final title in ['banana', 'Cherry', 'Apple']) {
      await ShowsStore.save(Show(feedUrl: '$prefix$title', title: title));
    }
    expect((await testShows()).map((s) => s.title), [
      'Apple',
      'banana',
      'Cherry',
    ]);
    for (var i = 0; i < 12; i++) {
      await ShowsStore.save(Show(feedUrl: '$prefix$i', title: 'Show $i'));
    }
    expect((await testShows()).length, 15);
  });

  test(
    'a show starts at 5 episodes, oldest first, and keeps its choice',
    () async {
      const url = '${prefix}a';
      await ShowsStore.save(const Show(feedUrl: url, title: 'A'));
      var found = await ShowsStore.find(url);
      expect(found?.autoDownload, 5);
      expect(found?.autoDownloadOrder, AutoDownloadOrder.oldestFirst);
      expect(found?.autoDownloadLabel, '5 episodes, oldest first');

      await ShowsStore.setAutoDownload(
        url,
        count: 10,
        order: AutoDownloadOrder.newestFirst,
      );
      // Saving the show again (as opening it does) keeps the choice.
      await ShowsStore.save(const Show(feedUrl: url, title: 'A2'));
      await ShowsStore.refresh(const Show(feedUrl: url, title: 'A3'));
      found = await ShowsStore.find(url);
      expect(found?.title, 'A3');
      expect(found?.autoDownload, 10);
      expect(found?.autoDownloadOrder, AutoDownloadOrder.newestFirst);
      expect(found?.autoDownloadLabel, '10 episodes, newest first');

      await ShowsStore.setAutoDownload(
        url,
        count: 0,
        order: AutoDownloadOrder.newestFirst,
      );
      expect((await ShowsStore.find(url))?.autoDownloadLabel, 'Off');
    },
  );

  test('tells listeners when shows change', () async {
    var calls = 0;
    void listener() => calls++;
    ShowsStore.changes.addListener(listener);
    await ShowsStore.save(const Show(feedUrl: '${prefix}a', title: 'A'));
    await ShowsStore.delete('${prefix}a');
    ShowsStore.changes.removeListener(listener);
    expect(calls, 2);
  });
}
