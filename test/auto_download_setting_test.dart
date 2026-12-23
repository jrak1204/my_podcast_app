import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/shows_store.dart';

void main() {
  test('only accepts saved numbers you can pick', () {
    for (final count in Show.autoDownloadChoices) {
      expect(Show.parseAutoDownload(count), count);
    }
    for (final bad in [null, -1, 2, 99, '5', 5.0]) {
      expect(Show.parseAutoDownload(bad), 5, reason: '$bad');
    }
  });

  test('an unknown order is oldest first', () {
    expect(AutoDownloadOrder.parse('newest'), AutoDownloadOrder.newestFirst);
    expect(AutoDownloadOrder.parse('oldest'), AutoDownloadOrder.oldestFirst);
    for (final bad in [null, '', 'Newest', 3]) {
      expect(AutoDownloadOrder.parse(bad), AutoDownloadOrder.oldestFirst);
    }
  });

  test('labels', () {
    expect(autoDownloadCount(0), 'Off');
    expect(autoDownloadCount(1), '1 episode');
    expect(autoDownloadCount(3), '3 episodes');
    expect(
      autoDownloadSummary(1, AutoDownloadOrder.newestFirst),
      '1 episode, newest first',
    );
    expect(autoDownloadSummary(0, AutoDownloadOrder.oldestFirst), 'Off');
    expect(
      const Show(feedUrl: 'f', title: 't').autoDownloadLabel,
      '5 episodes, oldest first',
    );
  });
}
