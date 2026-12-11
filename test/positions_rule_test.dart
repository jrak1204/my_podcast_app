// Runs on the PC: flutter test test/positions_rule_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/positions_store.dart';

void main() {
  const hour = Duration(hours: 1);
  Duration s(int seconds) => Duration(seconds: seconds);

  bool finished(
    Duration position, {
    Duration? length = hour,
    bool was = false,
  }) => PositionRecord.finishedAfter(
    position: position,
    length: length,
    wasFinished: was,
  );

  test('partway through is not finished', () {
    expect(finished(s(600)), isFalse);
  });

  test('within the last 30 seconds counts as finished', () {
    expect(finished(hour - s(31)), isFalse);
    expect(finished(hour - s(30)), isTrue);
    expect(finished(hour - s(5)), isTrue);
    expect(finished(hour), isTrue);
  });

  test('unknown length never counts as finished by position', () {
    expect(finished(s(3590), length: null), isFalse);
  });

  test('replaying a finished episode stays finished until 30 s in', () {
    expect(finished(s(10), was: true), isTrue);
    expect(finished(s(29), was: true), isTrue);
    expect(finished(s(30), was: true), isFalse);
  });

  PositionRecord record(Duration position, {required bool finished}) =>
      PositionRecord(
        episodeId: 'e',
        position: position,
        length: hour,
        finished: finished,
        updatedAt: DateTime(2026),
      );

  test('resume where you stopped; finished episodes start from 0:00', () {
    expect(record(s(600), finished: false).resumeAt, s(600));
    expect(record(hour, finished: true).resumeAt, Duration.zero);
  });

  test('row label: nothing when new, minutes left when started, Played', () {
    expect(record(Duration.zero, finished: false).progressLabel, isNull);
    expect(record(s(600), finished: false).progressLabel, '50 min left');
    expect(record(hour - s(40), finished: false).progressLabel, '1 min left');
    expect(record(s(61), finished: false).progressLabel, '59 min left');
    expect(record(hour, finished: true).progressLabel, 'Played');
  });
}
