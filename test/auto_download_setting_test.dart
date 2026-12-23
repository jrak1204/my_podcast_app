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
    expect(ReleaseOrder.parse('newest'), ReleaseOrder.newestFirst);
    expect(ReleaseOrder.parse('oldest'), ReleaseOrder.oldestFirst);
    for (final bad in [null, '', 'Newest', 3]) {
      expect(ReleaseOrder.parse(bad), ReleaseOrder.oldestFirst);
    }
  });

  test('labels', () {
    expect(autoDownloadCount(0), 'Off');
    expect(autoDownloadCount(1), '1 episode');
    expect(autoDownloadCount(3), '3 episodes');
    expect(
      autoDownloadSummary(1, ReleaseOrder.newestFirst),
      '1 episode, newest first',
    );
    expect(autoDownloadSummary(0, ReleaseOrder.oldestFirst), 'Off');
    expect(
      const Show(feedUrl: 'f', title: 't').autoDownloadLabel,
      '5 episodes, oldest first',
    );
  });
}
