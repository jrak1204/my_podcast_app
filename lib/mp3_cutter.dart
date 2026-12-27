import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'ad_rules.dart' show Gap;

/// Part of an MP3 file: which bytes, and the time where they really start.
class Mp3Slice {
  const Mp3Slice(this.from, this.to, this.startsAt);

  final int from;
  final int to;

  /// In seconds. A cut falls between two frames, so this can be a little
  /// before the time that was asked for.
  final double startsAt;

  int get bytes => to - from;
}

/// Where the sound is in an MP3 file, so pieces of it can be cut out without
/// changing or re-encoding anything. An MP3 is a row of small frames (about
/// 26 ms each) that each say how long they are.
class Mp3Map {
  const Mp3Map({
    required this.seconds,
    required this.end,
    required this.constantBitRate,
    required this.times,
    required this.offsets,
    required this.volumes,
  });

  /// How long the sound is, and the byte where it stops.
  final double seconds;
  final int end;

  /// Whether (nearly) all frames have the same bit rate. If not, Android's
  /// player can't seek exactly in the file.
  final bool constantBitRate;

  /// About every half second: the time, and the byte where that frame starts.
  final List<double> times;
  final List<int> offsets;

  /// Each frame's volume scale (0 to 255): how loud its sound can be. Written
  /// in the MP3 itself, so nothing has to be decoded.
  final Uint8List volumes;

  /// At or below this, a frame can't be heard. Found on real episodes.
  static const _silent = 135;

  int get bytes => end - offsets.first;

  double get _perFrame => seconds / volumes.length;

  /// How loud a stretch is, on the frames' own scale: the average of its
  /// louder half, so pauses between words don't count.
  double loudness(double from, double to) {
    final start = (from / _perFrame).round().clamp(0, volumes.length);
    final stop = (to / _perFrame).round().clamp(start, volumes.length);
    final sorted = volumes.sublist(start, stop)..sort();
    final louder = sorted.sublist(sorted.length ~/ 2);
    if (louder.isEmpty) return 0;
    return louder.fold(0, (sum, v) => sum + v) / louder.length;
  }

  /// Stretches of [least] seconds or more without any sound.
  List<Gap> silences({double least = 0.2}) {
    final found = <Gap>[];
    int? from;
    for (var i = 0; i <= volumes.length; i++) {
      if (i < volumes.length && volumes[i] <= _silent) {
        from ??= i;
      } else if (from != null) {
        if ((i - from) * _perFrame >= least) {
          found.add((start: from * _perFrame, end: i * _perFrame));
        }
        from = null;
      }
    }
    return found;
  }

  /// The sound from [from] to [to] seconds.
  Mp3Slice slice(double from, double to) {
    var start = 0;
    while (start + 1 < times.length && times[start + 1] <= from) {
      start++;
    }
    var stop = start + 1;
    while (stop < times.length && times[stop] < to) {
      stop++;
    }
    return Mp3Slice(
      offsets[start],
      stop < times.length ? offsets[stop] : end,
      times[start],
    );
  }

  /// Reads through a file, away from the screen's thread. Null if it isn't
  /// an MP3.
  static Future<Mp3Map?> read(String path) =>
      Isolate.run(() => _scan(File(path)));

  static Mp3Map? _scan(File file) {
    final reader = _Reader(file.openSync());
    try {
      return _scanFrames(reader);
    } finally {
      reader.close();
    }
  }

  static Mp3Map? _scanFrames(_Reader r) {
    const markEvery = 0.5;
    // Not finding a frame in this much data at the start: not an MP3.
    const giveUpAfter = 200 * 1000;

    final times = <double>[];
    final offsets = <int>[];
    final volumes = BytesBuilder();
    final perBitRate = <int, int>{};
    var pos = r.skipTags(0);
    final firstLook = pos;
    var time = 0.0;
    var frames = 0;
    var end = pos;
    var sawFirst = false;

    while (pos + 4 <= r.length) {
      final frame = _Frame.at(r, pos);
      // Lost the row of frames: look for two in a row, past any tags in
      // between (files made of several parts can have some halfway).
      if (frame == null) {
        final next = r.skipTags(pos);
        pos = next > pos ? next : pos + 1;
        while (pos + 4 <= r.length) {
          if (r.isTag(pos)) break;
          final found = _Frame.at(r, pos);
          if (found != null &&
              (pos + found.length + 4 > r.length ||
                  _Frame.at(r, pos + found.length) != null)) {
            break;
          }
          if (!sawFirst && pos - firstLook > giveUpAfter) return null;
          pos++;
        }
        continue;
      }
      if (!sawFirst) {
        if (pos + frame.length + 4 <= r.length &&
            _Frame.at(r, pos + frame.length) == null) {
          pos++;
          if (pos - firstLook > giveUpAfter) return null;
          continue;
        }
        sawFirst = true;
        // The first frame can hold only facts about the file, no sound.
        if (frame.isInfo(r, pos)) {
          pos += frame.length;
          continue;
        }
      }
      if (times.isEmpty || time - times.last >= markEvery) {
        times.add(time);
        offsets.add(pos);
      }
      volumes.addByte(frame.volume(r, pos));
      time += frame.seconds;
      frames++;
      perBitRate[frame.bitRate] = (perBitRate[frame.bitRate] ?? 0) + 1;
      pos += frame.length;
      end = pos > r.length ? r.length : pos;
    }
    if (frames < 10) return null;
    final most = perBitRate.values.reduce((a, b) => a > b ? a : b);
    return Mp3Map(
      seconds: time,
      end: end,
      constantBitRate: (frames - most) * 1000 <= frames,
      times: times,
      offsets: offsets,
      volumes: volumes.toBytes(),
    );
  }
}

/// One frame's header.
class _Frame {
  const _Frame(
    this.length,
    this.seconds,
    this.bitRate,
    this._factsAt, {
    required this.first,
    required this.mono,
    required this.checked,
  });

  final int length;
  final double seconds;
  final int bitRate;

  /// Where "Xing" or "Info" would be in a frame with facts about the file.
  final int _factsAt;

  /// MPEG 1 (and not 2 or 2.5), one channel, and whether there are two extra
  /// bytes to check the frame with.
  final bool first;
  final bool mono;
  final bool checked;

  static const _rates1 = [
    0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320, 0, //
  ];
  static const _rates2 = [
    0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160, 0, //
  ];
  static const _samples = [44100, 48000, 32000, 0];

  static _Frame? at(_Reader r, int pos) {
    if (pos + 4 > r.length || r[pos] != 0xFF) return null;
    final b = r[pos + 1], c = r[pos + 2], d = r[pos + 3];
    if (b & 0xE0 != 0xE0) return null;
    final version = (b >> 3) & 3; // 3: MPEG 1, 2: MPEG 2, 0: MPEG 2.5
    if (version == 1 || (b >> 1) & 3 != 1) return null; // only layer III
    final first = version == 3;
    final bitRate = (first ? _rates1 : _rates2)[c >> 4] * 1000;
    final perSecond =
        _samples[(c >> 2) & 3] ~/
        (first
            ? 1
            : version == 2
            ? 2
            : 4);
    if (bitRate == 0 || perSecond == 0) return null;
    final samples = first ? 1152 : 576;
    final mono = d >> 6 == 3;
    return _Frame(
      samples ~/ 8 * bitRate ~/ perSecond + ((c >> 1) & 1),
      samples / perSecond,
      bitRate,
      4 + (first ? (mono ? 17 : 32) : (mono ? 9 : 17)),
      first: first,
      mono: mono,
      checked: b & 1 == 0,
    );
  }

  /// The highest volume scale of the frame's parts that hold any sound.
  int volume(_Reader r, int pos) {
    final start = pos + 4 + (checked ? 2 : 0);
    if (start + _factsAt - 4 > r.length) return 0;
    int bits(int from, int count) {
      var value = 0;
      for (var i = from; i < from + count; i++) {
        value = value << 1 | (r[start + (i >> 3)] >> (7 - (i & 7)) & 1);
      }
      return value;
    }

    final channels = mono ? 1 : 2;
    var at = first ? 9 + (mono ? 5 : 3) + 4 * channels : 8 + (mono ? 1 : 2);
    var loudest = 0;
    for (var i = 0; i < (first ? 2 : 1) * channels; i++) {
      final size = bits(at, 12);
      final values = bits(at + 12, 9);
      final scale = bits(at + 21, 8);
      if ((size > 40 || values > 0) && scale > loudest) loudest = scale;
      at += first ? 59 : 63;
    }
    return loudest;
  }

  bool isInfo(_Reader r, int pos) =>
      r.textAt(pos + _factsAt, 'Xing') ||
      r.textAt(pos + _factsAt, 'Info') ||
      r.textAt(pos + 36, 'VBRI');
}

/// Reads a file's bytes by position, a megabyte at a time.
class _Reader {
  _Reader(this._file) : length = _file.lengthSync();

  final RandomAccessFile _file;
  final int length;
  static const _size = 1 << 20;
  Uint8List _part = Uint8List(0);
  int _start = 0;

  int operator [](int pos) {
    if (pos < _start || pos >= _start + _part.length) {
      // A little from before, since reading steps back a few bytes at times.
      _start = pos > 64 ? pos - 64 : 0;
      _file.setPositionSync(_start);
      _part = _file.readSync(_size);
    }
    return _part[pos - _start];
  }

  bool textAt(int pos, String text) {
    if (pos + text.length > length) return false;
    for (var i = 0; i < text.length; i++) {
      if (this[pos + i] != text.codeUnitAt(i)) return false;
    }
    return true;
  }

  bool isTag(int pos) =>
      textAt(pos, 'ID3') && pos + 10 <= length && this[pos + 3] < 0xFF;

  /// The position after any ID3 tags (title, artwork) at [pos].
  int skipTags(int pos) {
    while (isTag(pos)) {
      var size = 0;
      for (var i = 6; i < 10; i++) {
        size = size << 7 | (this[pos + i] & 0x7F);
      }
      pos += 10 + size + (this[pos + 5] & 0x10 != 0 ? 10 : 0);
    }
    return pos;
  }

  void close() => _file.closeSync();
}
