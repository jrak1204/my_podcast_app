// Runs on the emulator (real SQLite and Android's encrypted storage), not on
// the PC:
//   flutter test integration_test/ad_checks_test.dart -d emulator-5554
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:podcast_app/ad_checker.dart';
import 'package:podcast_app/ad_checks_store.dart';
import 'package:podcast_app/ad_rules.dart';
import 'package:podcast_app/downloads_store.dart';
import 'package:podcast_app/shows_store.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const feed = 'https://example.test/ads.xml';
  const id = '$feed|a';
  const record = DownloadRecord(
    episodeId: id,
    feedUrl: feed,
    showTitle: 'Test Show',
    episodeTitle: 'Episode a',
    audioUrl: 'https://example.test/a.mp3',
    fileName: 'a.mp3',
    status: DownloadStatus.downloading,
  );
  const ads = [AdBreak(Duration.zero, Duration(milliseconds: 58300))];

  Future<AdCheck?> find() async =>
      (await AdChecksStore.all()).where((c) => c.episodeId == id).firstOrNull;

  tearDown(() async {
    await DownloadsStore.delete(id);
    await ShowsStore.delete(feed);
  });

  test('a check is kept, with its work until it is done', () async {
    await DownloadsStore.save(record);
    const waiting = AdCheck(
      episodeId: id,
      state: AdCheckState.waiting,
      failures: 2,
    );
    expect(await AdChecksStore.save(waiting), isTrue);
    await AdChecksStore.saveWork(id, 'half');
    expect((await find())?.failures, 2);
    expect(await AdChecksStore.work(id), 'half');
    await AdChecksStore.save(
      const AdCheck(episodeId: id, state: AdCheckState.done, ads: ads),
    );
    expect((await find())?.ads, ads);
    expect(await AdChecksStore.work(id), isNull);
  });

  test('it goes with the download, and does not come back', () async {
    const done = AdCheck(episodeId: id, state: AdCheckState.done, ads: ads);
    await DownloadsStore.save(record);
    await AdChecksStore.save(done);
    // Downloading again: another file, which can have other ads.
    await DownloadsStore.save(record);
    expect(await find(), isNull);
    await AdChecksStore.save(done);
    await DownloadsStore.delete(id);
    expect(await find(), isNull);
    expect(await AdChecksStore.save(done), isFalse);
  });

  test('skipping is off for a show until you switch it on', () async {
    await ShowsStore.save(const Show(feedUrl: feed, title: 'Test Show'));
    expect((await ShowsStore.find(feed))?.skipAds, isFalse);
    await ShowsStore.setSkipAds(feed, true);
    expect((await ShowsStore.find(feed))?.skipAds, isTrue);
  });

  test("Android's encrypted storage works", () async {
    const storage = FlutterSecureStorage();
    await storage.write(key: 'test_only', value: 'hello');
    expect(await storage.read(key: 'test_only'), 'hello');
    await storage.delete(key: 'test_only');
    expect(await storage.read(key: 'test_only'), isNull);
  });

  test('Android says whether the network has a limit', () async {
    // Which one depends on the emulator; that it answers is what counts.
    printOnFailure('${await isOnWifi()}');
  });
}
