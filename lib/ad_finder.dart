import 'dart:convert';
import 'dart:io';

import 'ad_rules.dart';
import 'groq.dart';
import 'mp3_cutter.dart';

/// This file can't be checked: too big to send whole, or the player couldn't
/// jump to the right place in it.
class CannotCheck implements Exception {
  const CannotCheck(this.why);
  final String why;
}

/// What Groq has answered so far about one file. Saved after every answer, so
/// a check that is cut short carries on without asking again.
class AdWork {
  AdWork() : _texts = {}, _answers = {};
  AdWork._(this._texts, this._answers);

  final Map<String, List<Word>> _texts;
  final Map<String, String> _answers;

  String encode() => jsonEncode({'texts': _texts, 'answers': _answers});

  /// What [encode] wrote, or a fresh start if it can't be read.
  static AdWork decode(String? saved) {
    if (saved == null || saved.isEmpty) return AdWork();
    try {
      final json = jsonDecode(saved) as Map;
      return AdWork._(
        {
          for (final MapEntry(:key, :value) in (json['texts'] as Map).entries)
            key as String: [for (final w in value as List) Word.fromJson(w)],
        },
        {
          for (final MapEntry(:key, :value) in (json['answers'] as Map).entries)
            key as String: value as String,
        },
      );
    } catch (_) {
      return AdWork();
    }
  }
}

/// Finds the ads in one downloaded file.
class AdFinder {
  const AdFinder(this._service);

  final AdService _service;

  /// Audio types Groq takes, for files that aren't MP3.
  static const _types = {'m4a', 'mp4', 'ogg', 'flac', 'wav', 'webm'};

  /// Adds each answer to [work] and then calls [save]. Throws CannotCheck,
  /// or whatever the service throws; call again with the same [work] to
  /// carry on.
  Future<List<AdBreak>> find(
    File file,
    AdWork work,
    Future<void> Function() save,
  ) async {
    final map = await Mp3Map.read(file.path);
    final words = map == null
        ? await _wholeFile(file, work, save)
        : await _inPieces(file, map, work, save);

    final lines = linesOf(words);
    final text = numbered(lines);
    final marked = <int>{};
    for (final part in partsOf(text)) {
      final key = '${part.from}-${part.to}';
      var answer = work._answers[key];
      if (answer == null) {
        answer = await _service.findAds(
          text.sublist(part.from, part.to).join('\n'),
        );
        // Read it before keeping it: a broken answer has to be asked again.
        markedLines(answer, lines, part);
        work._answers[key] = answer;
        await save();
      }
      marked.addAll(markedLines(answer, lines, part));
    }
    final ads = breaksOf(marked, lines);
    if (map == null) return ads;
    return joined([
      ...sharpen(ads, lines, map.silences()),
      ...loudClips(words, map.silences(least: 0.6), map.seconds, map.loudness),
    ]);
  }

  Future<List<Word>> _wholeFile(
    File file,
    AdWork work,
    Future<void> Function() save,
  ) async {
    final type = file.path.split('.').last.toLowerCase();
    if (!_types.contains(type)) throw CannotCheck('not audio we know: $type');
    final size = await file.length();
    if (size > GroqModels.maxUpload) throw const CannotCheck('too big');
    return _textOf('whole', work, save, () {
      return _service.transcribe(file, 0, size, type);
    });
  }

  Future<List<Word>> _inPieces(
    File file,
    Mp3Map map,
    AdWork work,
    Future<void> Function() save,
  ) async {
    if (!map.constantBitRate) throw const CannotCheck('varying bit rate');

    /// The words in a stretch, with times from the start of the episode.
    Future<List<Word>> hear(String key, double from, double to) =>
        _textOf(key, work, save, () async {
          final slice = map.slice(from, to);
          final heard = await _service.transcribe(
            file,
            slice.from,
            slice.to,
            'mp3',
          );
          return [for (final w in heard) w.later(slice.startsAt)];
        });

    var words = <Word>[];
    final pieces = piecesOf(
      seconds: map.seconds,
      bytes: map.bytes,
      maxBytes: GroqModels.maxUpload,
    );
    for (final (i, piece) in pieces.indexed) {
      final heard = await hear('piece $i', piece.from, piece.to);
      words.addAll(heard.where(piece.keeps));
    }
    words.sort((a, b) => a.start.compareTo(b.start));

    for (final gap in missingStretches(words, map.seconds)) {
      var best = <Word>[];
      // A wider clip first; if that gives nothing, a tighter one can.
      for (final around in const [12.0, 4.0]) {
        final from = (gap.start - around).clamp(0.0, map.seconds);
        final to = (gap.end + around).clamp(0.0, map.seconds);
        final heard = await hear(
          'gap ${gap.start.toStringAsFixed(1)} $around',
          from,
          to,
        );
        final here = heard.where((w) => isInGap(w, gap)).toList();
        if (here.length > best.length) best = here;
        if (best.length > 4 || gap.end - gap.start < 20) break;
      }
      words = fillGap(words, gap, best);
    }
    return words;
  }

  Future<List<Word>> _textOf(
    String key,
    AdWork work,
    Future<void> Function() save,
    Future<List<Word>> Function() ask,
  ) async {
    final known = work._texts[key];
    if (known != null) return known;
    // Kept the way it's saved, so carrying on gives the same lines.
    final words = [for (final w in await ask()) Word.fromJson(w.toJson())];
    work._texts[key] = words;
    await save();
    return words;
  }
}
