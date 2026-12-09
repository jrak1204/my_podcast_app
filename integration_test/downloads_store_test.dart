// Runs on the emulator (real SQLite), not on the PC:
//   flutter test integration_test/downloads_store_test.dart -d emulator-5554
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:podcast_app/downloads_store.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const feed = 'https://example.test/feed.xml';

  DownloadRecord record(String guid, {String? audio}) {
    final audioUrl = audio ?? 'https://example.test/$guid.mp3';
    return DownloadRecord(
      episodeId:
          DownloadRecord.idFor(feedUrl: feed, guid: guid, audioUrl: audioUrl),
      feedUrl: feed,
      showTitle: 'Test Show',
      episodeTitle: 'Episode $guid',
      audioUrl: audioUrl,
      fileName: '$guid.mp3',
      status: DownloadStatus.downloading,
    );
  }

  tearDown(() async {
    for (final r in await DownloadsStore.forFeed(feed)) {
      await DownloadsStore.delete(r.episodeId);
    }
  });

  test('episode id uses guid plus feed, or audio address without a guid', () {
    expect(
      DownloadRecord.idFor(feedUrl: feed, guid: 'abc', audioUrl: 'x.mp3'),
      '$feed|abc',
    );
    expect(
      DownloadRecord.idFor(feedUrl: feed, guid: '  ', audioUrl: 'x.mp3'),
      'x.mp3',
    );
  });

  test('save, find, mark downloaded, list by show, delete', () async {
    final a = record('a');
    await DownloadsStore.save(a);

    final found = await DownloadsStore.find(a.episodeId);
    expect(found?.status, DownloadStatus.downloading);
    expect(found?.downloadedAt, isNull);
    expect(found?.episodeTitle, 'Episode a');

    await DownloadsStore.setStatus(a.episodeId, DownloadStatus.downloaded);
    final done = await DownloadsStore.find(a.episodeId);
    expect(done?.status, DownloadStatus.downloaded);
    expect(done?.downloadedAt, isNotNull);

    await DownloadsStore.save(record('b'));
    expect((await DownloadsStore.forFeed(feed)).length, 2);

    await DownloadsStore.delete(a.episodeId);
    expect(await DownloadsStore.find(a.episodeId), isNull);
    expect((await DownloadsStore.forFeed(feed)).length, 1);
  });

  test('saving the same episode again replaces it, not duplicates it',
      () async {
    await DownloadsStore.save(record('c'));
    await DownloadsStore.save(
        record('c').copyWith(status: DownloadStatus.failed));
    final rows = await DownloadsStore.forFeed(feed);
    expect(rows.length, 1);
    expect(rows.single.status, DownloadStatus.failed);
  });
}
