// Runs on the emulator (real SQLite and files), not on the PC:
//   flutter test integration_test/remove_show_test.dart -d emulator-5554
// Note: this reinstalls the app, which wipes its data.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:podcast_app/download_manager.dart';
import 'package:podcast_app/downloads_store.dart';
import 'package:podcast_app/positions_store.dart';
import 'package:podcast_app/remove_show.dart';
import 'package:podcast_app/shows_store.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const gone = 'https://example.test/gone';
  const stays = 'https://example.test/stays';

  test('removes the show, its files and rows, but not positions or other '
      'shows', () async {
    final docs = await getApplicationDocumentsDirectory();
    final folder = await Directory('${docs.path}/episodes').create();

    Future<File> addDownload(
      String feedUrl,
      String name,
      DownloadStatus status,
    ) async {
      await DownloadsStore.save(
        DownloadRecord(
          episodeId: '$feedUrl|$name',
          feedUrl: feedUrl,
          showTitle: 'Show',
          episodeTitle: name,
          audioUrl: '$feedUrl/$name.mp3',
          fileName: '$name.mp3',
          status: status,
        ),
      );
      return File('${folder.path}/$name.mp3').writeAsString('audio');
    }

    await ShowsStore.save(const Show(feedUrl: gone, title: 'Gone'));
    await ShowsStore.save(const Show(feedUrl: stays, title: 'Stays'));
    final goneFile = await addDownload(gone, 'a', DownloadStatus.downloaded);
    await addDownload(gone, 'b', DownloadStatus.failed);
    final staysFile = await addDownload(stays, 'c', DownloadStatus.downloaded);
    await PositionsStore.save(
      episodeId: '$gone|a',
      position: const Duration(minutes: 5),
      length: const Duration(hours: 1),
    );
    await DownloadManager.instance.init();
    expect(DownloadManager.instance.recordsForFeed(gone).length, 2);

    await removeShow(gone);

    expect(await ShowsStore.find(gone), isNull);
    expect(await DownloadsStore.forFeed(gone), isEmpty);
    expect(DownloadManager.instance.recordsForFeed(gone), isEmpty);
    expect(await goneFile.exists(), isFalse);
    expect(
      (await PositionsStore.find('$gone|a'))?.position,
      const Duration(minutes: 5),
    );

    expect(await ShowsStore.find(stays), isNotNull);
    expect((await DownloadsStore.forFeed(stays)).length, 1);
    expect(await staysFile.exists(), isTrue);

    await removeShow(stays);
    await PositionsStore.delete('$gone|a');
  });
}
