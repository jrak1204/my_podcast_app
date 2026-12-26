import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/episode_label.dart';
import 'package:podcast_app/episode_type.dart';
import 'package:podcast_app/feed_loader.dart';

String feed(String items) => '''
<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0" xmlns:itunes="http://www.itunes.com/dtds/podcast-1.0.dtd">
<channel><title>Café Show</title>$items</channel></rss>''';

String item(String title, {String? type, int? number}) =>
    '<item><title>$title</title><guid>$title</guid>'
    '${number == null ? '' : '<itunes:episode>$number</itunes:episode>'}'
    '${type == null ? '' : '<itunes:episodeType>$type</itunes:episodeType>'}'
    '<enclosure url="https://example.test/$title.mp3" length="1" '
    'type="audio/mpeg"/></item>';

void main() {
  late Directory temp;
  setUp(() => temp = Directory.systemTemp.createTempSync('feed_test'));
  tearDown(() => temp.deleteSync(recursive: true));

  test('episodes get the type their feed gives them', () async {
    final podcast = await parseFeed(
      feed(
        item('Soon', type: 'trailer') +
            item('One', type: 'full', number: 1) +
            item('Extra', type: ' Bonus ', number: 2) +
            item('Plain') +
            item('Odd', type: 'something'),
      ),
      tempDir: temp,
    );
    expect(podcast.title, 'Café Show');
    expect(podcast.episodes.map(episodeTypeOf), [
      EpisodeType.trailer,
      null,
      EpisodeType.bonus,
      null,
      null,
    ]);
    expect(podcast.episodes.map((e) => numberedTitle(e, withSeason: false)), [
      'Trailer: Soon',
      'E1: One',
      'Bonus: Extra',
      'Plain',
      'Odd',
    ]);
  });

  test('the temporary file is cleaned up, also when reading fails', () async {
    await parseFeed(feed(item('One')), tempDir: temp);
    await expectLater(
      parseFeed('not a feed', tempDir: temp),
      throwsA(anything),
    );
    expect(temp.listSync(), isEmpty);
  });

  test('several feeds can load at once', () async {
    final shows = await Future.wait([
      for (var i = 0; i < 5; i++)
        parseFeed(feed(item('Show $i')), tempDir: temp),
    ]);
    expect(shows.map((s) => s.episodes.single.title), [
      for (var i = 0; i < 5; i++) 'Show $i',
    ]);
  });
}
