import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/download_manager.dart';
import 'package:podcast_app/downloads_store.dart';
import 'package:podcast_app/episode_facts.dart';

void main() {
  DownloadRecord record({String id = 'feed|abc'}) => DownloadRecord(
    episodeId: id,
    feedUrl: 'feed',
    showTitle: 'Show',
    episodeTitle: 'Title',
    audioUrl: 'https://example.test/a.mp3',
    fileName: 'a.mp3',
    status: DownloadStatus.failed,
    publishedAt: DateTime(2019, 10, 15),
    length: const Duration(minutes: 47),
    description: '<p>About</p>',
  );

  test('a row keeps the length and description', () {
    final copy = DownloadRecord.fromRow(record().toRow());
    expect(copy.length, const Duration(minutes: 47));
    expect(copy.description, '<p>About</p>');
    final finished = record().copyWith(status: DownloadStatus.downloaded);
    expect(finished.length, const Duration(minutes: 47));
    expect(finished.description, '<p>About</p>');
  });

  test('rows from before 0.10 have neither', () {
    final row = record().toRow()
      ..remove('length_ms')
      ..remove('description');
    final old = DownloadRecord.fromRow(row);
    expect(old.length, isNull);
    expect(old.description, isNull);
  });

  test('the episode made from a row has the same ID and its details', () {
    for (final id in ['feed|abc', 'https://example.test/a.mp3']) {
      final episode = DownloadManager.episodeFromRecord(record(id: id));
      expect(DownloadManager.episodeIdFor('feed', episode), id);
      expect(episode.description, '<p>About</p>');
      expect(episodeFacts(episode), ['Oct 15, 2019', '47 min']);
    }
  });
}
