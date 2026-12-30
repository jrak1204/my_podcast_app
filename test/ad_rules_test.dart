import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/ad_rules.dart';

/// Words of half a second, one per second from [start].
List<Word> say(String text, double start) => [
  for (final (i, w) in text.split(' ').indexed)
    Word(start + i, start + i + 0.5, w),
];

void main() {
  group('pieces', () {
    test('a small episode is one piece', () {
      final pieces = piecesOf(seconds: 600, bytes: 9000000, maxBytes: 23000000);
      expect(pieces, hasLength(1));
      expect((pieces.first.from, pieces.first.to), (0, 600));
    });

    test('a big one is cut with an overlap, and each word kept once', () {
      final pieces = piecesOf(
        seconds: 2400,
        bytes: 46000001,
        maxBytes: 23000000,
      );
      expect(pieces.map((p) => (p.from, p.to)), [
        (0, 804),
        (796, 1604),
        (1596, 2400),
      ]);
      for (final at in [0.0, 799.9, 800.0, 1602.0, 2399.0]) {
        final word = Word(at, at, 'x');
        expect(pieces.where((p) => p.keeps(word)), hasLength(1), reason: '$at');
      }
    });

    test('a small file of a long episode is still cut every 20 minutes', () {
      expect(
        piecesOf(seconds: 3600, bytes: 1000, maxBytes: 23000000),
        hasLength(3),
      );
    });
  });

  group('missing stretches', () {
    test('at the start, in the middle and at the end', () {
      final words = [...say('a b c d e', 20), ...say('f g h i j', 40)];
      expect(missingStretches(words, 60), [
        (start: 0.0, end: 20.0),
        (start: 24.5, end: 40.0),
        (start: 44.5, end: 60.0),
      ]);
    });

    test('a few made-up words between two silences belong to the stretch', () {
      final words = [
        ...say('a b c d e f', 0),
        ...say('Thank you.', 18),
        ...say('g h i j k l', 32),
      ];
      expect(missingStretches(words, 38), [(start: 5.5, end: 32.0)]);
    });

    test('short silences are left alone', () {
      final words = [...say('a b c d e f', 0), ...say('g h i j k l', 13)];
      expect(missingStretches(words, 19), isEmpty);
    });

    test('only the longest ones, in order of time', () {
      final words = [
        ...say('a b c d e f', 10),
        ...say('g h i j k l', 40),
        ...say('m n o p q r', 60),
      ];
      expect(missingStretches(words, 66, most: 2), [
        (start: 15.5, end: 40.0),
        (start: 45.5, end: 60.0),
      ]);
    });

    test('what is heard the second time replaces the filler', () {
      const gap = (start: 5.0, end: 30.0);
      final words = [...say('before', 0), ...say('you', 15), ...say('on', 31)];
      final filled = fillGap(words, gap, say('support for the show', 10));
      expect(
        filled.map((w) => w.text).join(' '),
        'before support for the show on',
      );
      expect(fillGap(words, gap, const []), words);
    });
  });

  test('lines end at a sentence or a pause', () {
    final lines = linesOf([
      ...say('Hello there. How', 0),
      ...say('are you', 10),
    ]);
    expect(lines.map((l) => l.text), ['Hello there.', 'How', 'are you']);
    expect((lines.last.start, lines.last.end), (10, 11.5));
    expect(numbered(lines), [
      '1|Hello there.',
      '2|How',
      '3|[pause 8s] are you',
    ]);
  });

  group('parts', () {
    test('overlap, and cover every line', () {
      final lines = List.generate(100, (i) => 'x' * 99);
      expect(partsOf(lines, maxChars: 4000), [
        (from: 0, to: 40),
        (from: 15, to: 55),
        (from: 30, to: 70),
        (from: 45, to: 85),
        (from: 60, to: 100),
      ]);
    });

    test('never gets stuck on long lines', () {
      final parts = partsOf(List.generate(10, (i) => 'x' * 5000));
      expect(parts.last.to, 10);
      expect(partsOf(['x' * 99999]), [(from: 0, to: 1)]);
      expect(partsOf(const []), isEmpty);
    });
  });

  group('the answer', () {
    final lines = [
      for (final (i, text) in [
        'Welcome to the show.',
        'Support for this show comes from Acme.',
        'Go to acme.com today.',
        'And now the story.',
      ].indexed)
        Line(i * 20, i * 20 + 19, text),
    ];
    const all = (from: 0, to: 4);

    test('line numbers', () {
      expect(markedLines('{"ads":[{"first":2,"last":3}]}', lines, all), {2, 3});
      expect(markedLines('{"ads":[]}', lines, all), isEmpty);
    });

    test('the quoted words win from a number that is off', () {
      const answer =
          '{"ads":[{"first":1,"first_words":"Support for this show",'
          '"last":4,"last_words":"to acme.com today."}]}';
      expect(markedLines(answer, lines, all), {2, 3});
    });

    test('words that fit nowhere leave the number as it is', () {
      const answer =
          '{"ads":[{"first":2,"first_words":"Something else",'
          '"last":"3","last_words":""}]}';
      expect(markedLines(answer, lines, all), {2, 3});
    });

    test('lines outside the part are ignored', () {
      const answer = '{"ads":[{"first":1,"last":2},{"first":4,"last":9}]}';
      expect(markedLines(answer, lines, (from: 1, to: 4)), isEmpty);
    });

    test('a broken answer is an error, not "no ads"', () {
      expect(() => markedLines('{"ads":[', lines, all), throwsFormatException);
      expect(() => markedLines('{}', lines, all), throwsFormatException);
    });
  });

  group('sharper edges', () {
    AdBreak ad(double a, double b) => AdBreak(
      Duration(milliseconds: (a * 1000).round()),
      Duration(milliseconds: (b * 1000).round()),
    );
    const lines = [
      Line(0, 90, 'story'),
      Line(100, 104, 'missed'),
      Line(106, 160, 'ad'),
      Line(168, 200, 'story'),
    ];

    test('start after the silence before it, end after the one behind it', () {
      expect(
        sharpen(
          [ad(106, 160)],
          lines,
          [
            (start: 40.0, end: 41.0),
            (start: 98.0, end: 99.0),
            (start: 166.0, end: 167.0),
            (start: 180.0, end: 181.0),
          ],
        ),
        [ad(99, 167)],
      );
    });

    test('silences further away, or after the next words, do nothing', () {
      expect(
        sharpen(
          [ad(106, 160)],
          lines,
          [(start: 79.0, end: 80.9), (start: 169.0, end: 170.0)],
        ),
        [ad(106, 160)],
      );
    });

    test('an ad that opens with a scene starts at the scene', () {
      expect(
        sharpen(
          [ad(106, 160)],
          lines,
          [(start: 60.0, end: 61.0), (start: 84.0, end: 85.0)],
        ),
        [ad(85, 160)],
      );
    });

    test('an ad that opens the episode starts at zero', () {
      const opening = [Line(1.5, 60, 'ad'), Line(70, 90, 'story')];
      expect(sharpen([ad(1.5, 60)], opening, const []), [ad(0, 60)]);
    });

    test('overlapping breaks become one', () {
      expect(joined([ad(50, 60), ad(0, 20), ad(10, 15), ad(20, 30)]), [
        ad(0, 30),
        ad(50, 60),
      ]);
    });
  });

  group('loud clips of the show itself', () {
    // A clip of 10 seconds, then the host in stretches of 9 seconds.
    final silences = [
      for (var i = 1; i < 12; i++) (start: i * 10.0, end: i * 10.0 + 1),
    ];
    final clip = say('Get bonus episodes. Subscribe now.', 2);
    double loud(double from, double to) => from == 0 ? 160 : 155;
    List<AdBreak> find(
      List<Word> words, {
      double Function(double, double)? level,
      List<Gap>? quiet,
    }) => loudClips(words, quiet ?? silences, 120, level ?? loud);

    test('are found, up to the end of the silence', () {
      expect(find(clip), [const AdBreak(Duration.zero, Duration(seconds: 11))]);
    });

    test('calm ones the host reads stay in', () {
      expect(find(clip, level: (_, _) => 155), isEmpty);
      expect(find(say('Please subscribe to the show.', 32)), isEmpty);
    });

    test('loud music and loud story stay in', () {
      expect(find(const []), isEmpty);
      expect(find(say('Welcome to the show', 2)), isEmpty);
    });

    test('nothing is guessed when the sound has no silences', () {
      expect(find(clip, quiet: const []), isEmpty);
    });
  });

  group('breaks', () {
    AdBreak seconds(int a, int b) =>
        AdBreak(Duration(seconds: a), Duration(seconds: b));
    List<Line> every(int length) => [
      for (var i = 0; i < 20; i++)
        Line((i * length).toDouble(), (i + 1) * length - 1, 'x'),
    ];

    test('gaps under 30 seconds are filled, longer ones not', () {
      expect(breaksOf({1, 2, 5, 6, 12}, every(10)), [seconds(0, 59)]);
      expect(breaksOf({1, 2, 6, 7}, every(10)), [
        seconds(0, 19),
        seconds(50, 69),
      ]);
    });

    test('anything under 10 seconds is dropped', () {
      expect(breaksOf({3}, every(10)), isEmpty);
      expect(breaksOf({3}, every(11)), [seconds(22, 32)]);
    });

    test('saved and read back', () {
      final ads = [seconds(0, 59), seconds(100, 130)];
      expect(AdBreak.decode(AdBreak.encode(ads)), ads);
      expect(AdBreak.decode('oops'), isEmpty);
      expect(AdBreak.decode(null), isEmpty);
    });
  });
}
