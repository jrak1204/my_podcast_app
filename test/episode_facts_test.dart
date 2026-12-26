import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/episode_facts.dart';
import 'package:podcast_search/podcast_search.dart';

void main() {
  Episode episode({DateTime? date, Duration? length}) => Episode(
    guid: 'a',
    title: 'a',
    description: '',
    length: 0,
    publicationDate: date,
    duration: length,
  );

  test('shows the date and the length', () {
    expect(
      episodeFacts(
        episode(
          date: DateTime(2019, 10, 15),
          length: const Duration(minutes: 46, seconds: 40),
        ),
      ),
      ['Oct 15, 2019', '47 min'],
    );
  });

  test('the real length beats the one in the feed', () {
    final e = episode(length: const Duration(minutes: 58));
    expect(episodeFacts(e, realLength: const Duration(minutes: 61)), [
      '61 min',
    ]);
    expect(episodeFacts(e, realLength: Duration.zero), ['58 min']);
  });

  test('leaves out what the feed does not say', () {
    expect(episodeFacts(episode()), isEmpty);
    expect(episodeFacts(episode(length: Duration.zero)), isEmpty);
    expect(episodeFacts(episode(date: DateTime(2026, 1, 2))), ['Jan 2, 2026']);
  });

  test('long episodes stay in minutes, short ones are at least one', () {
    expect(formatLength(const Duration(hours: 2)), '120 min');
    expect(formatLength(const Duration(seconds: 12)), '1 min');
  });

  test('the date is the one on the phone', () {
    final late = DateTime(2020, 12, 31, 23, 30);
    expect(formatDate(late.toUtc()), 'Dec 31, 2020');
  });
}
