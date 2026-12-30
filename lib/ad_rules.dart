import 'dart:convert';

/// The rules for finding ads in the text of an episode, apart from the audio
/// and the network. The numbers come from the test on real episodes; see
/// .scratch/v1.0/map.md.

/// A stretch to skip.
class AdBreak {
  const AdBreak(this.start, this.end);

  final Duration start;
  final Duration end;

  Duration get length => end - start;

  static String encode(List<AdBreak> ads) => jsonEncode([
    for (final ad in ads) [ad.start.inMilliseconds, ad.end.inMilliseconds],
  ]);

  /// What [encode] wrote, or nothing if it can't be read.
  static List<AdBreak> decode(String? saved) {
    if (saved == null || saved.isEmpty) return const [];
    try {
      return [
        for (final pair in jsonDecode(saved) as List)
          AdBreak(
            Duration(milliseconds: (pair as List)[0] as int),
            Duration(milliseconds: pair[1] as int),
          ),
      ];
    } catch (_) {
      return const [];
    }
  }

  @override
  bool operator ==(Object other) =>
      other is AdBreak && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'AdBreak($start, $end)';
}

/// One word that was heard, with its times in seconds.
class Word {
  const Word(this.start, this.end, this.text);

  final double start;
  final double end;
  final String text;

  double get middle => (start + end) / 2;

  Word later(double by) => Word(start + by, end + by, text);

  List<Object> toJson() => [
    (start * 100).round() / 100,
    (end * 100).round() / 100,
    text,
  ];

  static Word fromJson(Object? json) {
    final list = json as List;
    return Word(
      (list[0] as num).toDouble(),
      (list[1] as num).toDouble(),
      list[2] as String,
    );
  }
}

/// A piece of an episode to turn into text: from [from] to [to] seconds,
/// keeping only the words from [keepFrom] up to [keepTo].
class Piece {
  const Piece(this.from, this.to, this.keepFrom, this.keepTo);

  final double from;
  final double to;
  final double keepFrom;
  final double keepTo;

  bool keeps(Word word) => word.middle >= keepFrom && word.middle < keepTo;
}

/// Splits [seconds] of audio ([bytes] big) into equal pieces that overlap.
List<Piece> piecesOf({
  required double seconds,
  required int bytes,
  required int maxBytes,
  double maxSeconds = 1200,
  double overlap = 8,
}) {
  final bySize = (bytes / maxBytes).ceil();
  final byTime = (seconds / maxSeconds).ceil();
  final count = [bySize, byTime, 1].reduce((a, b) => a > b ? a : b);
  final step = seconds / count;
  return [
    for (var i = 0; i < count; i++)
      Piece(
        i == 0 ? 0 : i * step - overlap / 2,
        i == count - 1 ? seconds : (i + 1) * step + overlap / 2,
        i == 0 ? double.negativeInfinity : i * step,
        i == count - 1 ? double.infinity : (i + 1) * step,
      ),
  ];
}

/// A stretch without words.
typedef Gap = ({double start, double end});

/// Stretches of over 8 seconds where nothing was heard, which can be speech
/// that was left out. A few stray words between two silences count as part
/// of the stretch: that's what is made up over missing speech. At most
/// [most], the longest ones, in order of time.
List<Gap> missingStretches(List<Word> words, double seconds, {int most = 15}) {
  final found = <(double, double, int)>[];
  var heardUntil = 0.0;
  for (var i = 0; i <= words.length; i++) {
    final start = i < words.length ? words[i].start : seconds;
    final end = i < words.length ? words[i].end : seconds;
    if (start - heardUntil > 5) {
      if (found.isNotEmpty && i - found.last.$3 <= 4) {
        found.last = (found.last.$1, start, i);
      } else {
        found.add((heardUntil, start, i));
      }
    }
    if (end > heardUntil) heardUntil = end;
  }
  final long = [
    for (final (start, end, _) in found)
      if (end - start > 8) (start: start, end: end),
  ];
  long.sort((a, b) => (b.end - b.start).compareTo(a.end - a.start));
  return long.take(most).toList()..sort((a, b) => a.start.compareTo(b.start));
}

/// Whether [word], heard again in a clip, belongs in [gap].
bool isInGap(Word word, Gap gap) =>
    word.middle >= gap.start - 0.05 && word.middle <= gap.end + 0.05;

/// Puts what was heard the second time ([found]) in the place of what was
/// there, unless it's less.
List<Word> fillGap(List<Word> words, Gap gap, List<Word> found) {
  bool old(Word w) => w.middle > gap.start && w.middle < gap.end;
  if (found.length < words.where(old).length) return words;
  return [...words.where((w) => !old(w)), ...found]
    ..sort((a, b) => a.start.compareTo(b.start));
}

/// A sentence, or part of one.
class Line {
  const Line(this.start, this.end, this.text);

  final double start;
  final double end;
  final String text;
}

/// Joins words into lines: a new one after a sentence or a pause.
List<Line> linesOf(List<Word> words) {
  final lines = <Line>[];
  var current = <Word>[];
  void close() {
    if (current.isEmpty) return;
    lines.add(
      Line(
        current.first.start,
        current.last.end,
        current.map((w) => w.text.trim()).join(' '),
      ),
    );
    current = [];
  }

  for (final word in words) {
    if (current.isNotEmpty) {
      final last = current.last;
      if (word.start - last.end > 1 ||
          RegExp(r'[.?!]$').hasMatch(last.text.trim())) {
        close();
      }
    }
    current.add(word);
  }
  close();
  return lines;
}

/// The lines as the model gets them: "12|[pause 8s] Welcome back."
List<String> numbered(List<Line> lines) => [
  for (final (i, line) in lines.indexed)
    '${i + 1}|${_pause(line.start - (i == 0 ? 0 : lines[i - 1].end))}'
        '${line.text}',
];

String _pause(double seconds) =>
    seconds >= 3 ? '[pause ${seconds.round()}s] ' : '';

/// Some of the numbered lines: from index [from] up to [to].
typedef Part = ({int from, int to});

/// Splits the lines into parts the free limit allows, overlapping so an ad on
/// the edge is seen whole at least once.
List<Part> partsOf(
  List<String> numbered, {
  int maxChars = 15500,
  int overlap = 25,
}) {
  final parts = <Part>[];
  var from = 0;
  while (from < numbered.length) {
    var to = from;
    var chars = 0;
    while (to < numbered.length &&
        (to == from || chars + numbered[to].length + 1 <= maxChars)) {
      chars += numbered[to].length + 1;
      to++;
    }
    parts.add((from: from, to: to));
    if (to == numbered.length) break;
    from = to - overlap > from ? to - overlap : to;
  }
  return parts;
}

/// The numbers of the lines the model marked in one part. The words it quotes
/// are checked against the lines around the number it gave: if they fit a
/// neighbour, the words win. Throws a FormatException if the answer isn't
/// what was asked for.
Set<int> markedLines(String answer, List<Line> lines, Part part) {
  final Object? json = jsonDecode(answer);
  final ads = json is Map ? json['ads'] : null;
  if (ads is! List) throw const FormatException('No list of ads');
  final marked = <int>{};
  for (final ad in ads) {
    if (ad is! Map) continue;
    var first = _number(ad['first']);
    var last = _number(ad['last']);
    if (first == null || last == null) continue;
    first = _byWords(lines, first, '${ad['first_words'] ?? ''}', atStart: true);
    last = _byWords(lines, last, '${ad['last_words'] ?? ''}', atStart: false);
    if (first <= part.from || last < first || last > part.to) continue;
    marked.addAll([for (var n = first; n <= last; n++) n]);
  }
  return marked;
}

int? _number(Object? value) => switch (value) {
  final num n => n.toInt(),
  final String s => int.tryParse(s),
  _ => null,
};

List<String> _plainWords(String text) => text
    .toLowerCase()
    .replaceAll(RegExp(r'\[pause[^\]]*\]'), '')
    .replaceAll(RegExp(r'[^a-z0-9 ]'), '')
    .split(' ')
    .where((w) => w.isNotEmpty)
    .toList();

int _byWords(
  List<Line> lines,
  int number,
  String quote, {
  required bool atStart,
}) {
  List<String> edge(List<String> words, int count) => atStart
      ? words.take(count).toList()
      : words.skip(words.length > count ? words.length - count : 0).toList();
  final wanted = edge(_plainWords(quote), 4);
  if (wanted.isEmpty) return number;
  for (final by in const [0, 1, -1, 2, -2, 3, -3]) {
    final n = number + by;
    if (n < 1 || n > lines.length) continue;
    final there = edge(_plainWords(lines[n - 1].text), wanted.length);
    if (there.join(' ') == wanted.join(' ')) return n;
  }
  return number;
}

/// Turns marked lines into breaks: gaps under 30 seconds between ads belong
/// to the break, and anything under 10 seconds is dropped as a mistake.
List<AdBreak> breaksOf(Set<int> marked, List<Line> lines) {
  final found = <(double, double)>[];
  int? previous;
  for (final n in marked.toList()..sort()) {
    final line = lines[n - 1];
    if (found.isNotEmpty &&
        (previous == n - 1 || line.start - found.last.$2 < 30)) {
      found.last = (found.last.$1, line.end);
    } else {
      found.add((line.start, line.end));
    }
    previous = n;
  }
  return [
    for (final (start, end) in found)
      if (end - start >= 10) AdBreak(_time(start), _time(end)),
  ];
}

/// Moves the edges of breaks to the silences around them. An ad's music starts
/// seconds before its first word, and an inserted ad comes right after a short
/// silence, so without this the start of a loud ad would still be heard.
///
/// It looks back 25 seconds, because some ads open with a little scene that
/// doesn't sound like an ad yet, such as an alarm clock and "time to wake up".
///
/// This only sharpens breaks that were already found: hosts can pause in
/// silence too, so a silence says nothing by itself.
List<AdBreak> sharpen(List<AdBreak> ads, List<Line> lines, List<Gap> silences) {
  final sharp = <AdBreak>[];
  for (final ad in ads) {
    var start = ad.start.inMilliseconds / 1000;
    var end = ad.end.inMilliseconds / 1000;
    final before = silences
        .where((s) => s.end >= start - 25 && s.end <= start + 1)
        .lastOrNull;
    if (before != null) {
      start = before.end;
    } else if (start < 10 && !lines.any((l) => l.end <= start + 0.01)) {
      start = 0;
    }
    // Never past the start of what is said next.
    final next = lines
        .where((l) => l.start >= end - 0.01)
        .map((l) => l.start)
        .firstOrNull;
    final latest = next == null || next + 0.5 > end + 10
        ? end + 10
        : next + 0.5;
    final after = silences
        .where((s) => s.start >= end - 1 && s.start <= latest)
        .firstOrNull;
    if (after != null) end = after.end;
    if (end > start) sharp.add(AdBreak(_time(start), _time(end)));
  }
  return joined(sharp);
}

/// The breaks in order, with overlapping ones made into one.
List<AdBreak> joined(List<AdBreak> ads) {
  final sorted = [...ads]..sort((a, b) => a.start.compareTo(b.start));
  final result = <AdBreak>[];
  for (final ad in sorted) {
    if (result.isNotEmpty && ad.start <= result.last.end) {
      final last = result.last;
      result.last = AdBreak(last.start, ad.end > last.end ? ad.end : last.end);
    } else {
      result.add(ad);
    }
  }
  return result;
}

Duration _time(double seconds) =>
    Duration(milliseconds: (seconds * 1000).round());

/// Words a show uses to sell its own subscription.
final _selling = RegExp(
  r'\b(subscribe|ad-free|ad free|without ads|bonus episodes?|membership|'
  r'become a member|patreon|sign up|join)\b',
  caseSensitive: false,
);

/// Loud clips a show inserts for itself, such as a "Subscribe now" opener.
/// A clip has to be all of these, so theme music, the story and promos the
/// host reads calmly stay in:
///  - 5 to 60 seconds, alone between two silences of over 0.6 seconds;
///  - it sells the show's own subscription;
///  - louder than the show itself, which is the middle one of the other
///    stretches.
///
/// [silences] are those of 0.6 seconds and more; [loudness] measures from one
/// time to another.
List<AdBreak> loudClips(
  List<Word> words,
  List<Gap> silences,
  double seconds,
  double Function(double from, double to) loudness,
) {
  final stretches = <Gap>[];
  var from = 0.0;
  for (final silence in [...silences, (start: seconds, end: seconds)]) {
    if (silence.start - from >= 5) {
      stretches.add((start: from, end: silence.start));
    }
    from = silence.end;
  }
  // Too few to tell what is normal for this show.
  if (stretches.length < 5) return const [];
  final levels = [for (final s in stretches) loudness(s.start, s.end)];
  final normal = ([...levels]..sort())[levels.length ~/ 2];

  final clips = <AdBreak>[];
  for (final (i, stretch) in stretches.indexed) {
    if (stretch.end - stretch.start > 60 || levels[i] < normal + 1) continue;
    final text = words
        .where((w) => w.middle >= stretch.start && w.middle <= stretch.end)
        .map((w) => w.text)
        .join(' ');
    if (!_selling.hasMatch(text)) continue;
    // On to the end of the silence behind it.
    final after = silences.where((s) => s.start >= stretch.end).firstOrNull;
    clips.add(
      AdBreak(
        // A clip that opens the episode: from the very start.
        _time(stretch.start < 3 ? 0 : stretch.start),
        _time(after?.end ?? stretch.end),
      ),
    );
  }
  return clips;
}
