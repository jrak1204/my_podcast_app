import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/mp3_cutter.dart';

/// One silent MPEG 1 frame at 44.1 kHz. [rate] 9 is 128 kbit/s, 11 is 192.
/// [volume] is the volume scale of its four parts.
Uint8List frame({int rate = 9, String? facts, int volume = 0}) {
  const kbit = {9: 128, 11: 192};
  final bytes = Uint8List(144 * kbit[rate]! * 1000 ~/ 44100);
  bytes.setAll(0, [0xFF, 0xFB, rate << 4, 0x44]);
  if (facts != null) bytes.setAll(36, facts.codeUnits);
  if (volume > 0) {
    void put(int at, int count, int value) {
      for (var i = 0; i < count; i++) {
        if (value >> (count - 1 - i) & 1 == 1) {
          bytes[4 + ((at + i) >> 3)] |= 0x80 >> ((at + i) & 7);
        }
      }
    }

    for (var part = 0; part < 4; part++) {
      put(20 + part * 59, 12, 100); // size
      put(20 + part * 59 + 12, 9, 10); // values
      put(20 + part * 59 + 21, 8, volume);
    }
  }
  return bytes;
}

List<int> frames(int count, {int rate = 9, int volume = 0}) => [
  for (var i = 0; i < count; i++) ...frame(rate: rate, volume: volume),
];

/// An ID3 tag with artwork that looks like the start of a frame.
List<int> tag(int size) => [
  ...'ID3'.codeUnits, 4, 0, 0, //
  size >> 21 & 127, size >> 14 & 127, size >> 7 & 127, size & 127,
  for (var i = 0; i < size; i++) i % 4 == 0 ? 0xFF : 0xFB,
];

const perFrame = 1152 / 44100;

void main() {
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('mp3'));
  tearDown(() => folder.deleteSync(recursive: true));

  Future<Mp3Map?> read(List<int> bytes) {
    final file = File('${folder.path}/x.mp3')..writeAsBytesSync(bytes);
    return Mp3Map.read(file.path);
  }

  test('skips the tag and the facts frame, and counts the rest', () async {
    final head = [...tag(5000), ...frame(facts: 'Info')];
    final map = (await read([...head, ...frames(1000)]))!;
    expect(map.seconds, closeTo(1000 * perFrame, 0.001));
    expect(map.offsets.first, head.length);
    expect(map.end, head.length + 1000 * frame().length);
    expect(map.constantBitRate, isTrue);
  });

  test('cuts at the start of a frame, just before the time asked', () async {
    final map = (await read(frames(1000)))!;
    final slice = map.slice(10, 15);
    expect(slice.from % frame().length, 0);
    expect(slice.startsAt, inInclusiveRange(9.4, 10));
    expect(
      slice.startsAt,
      closeTo(slice.from ~/ frame().length * perFrame, 0.001),
    );
    final until = slice.to ~/ frame().length * perFrame;
    expect(until, inInclusiveRange(15, 15.6));
  });

  test('the whole file, from the first to the last frame', () async {
    final map = (await read(frames(1000)))!;
    final slice = map.slice(0, map.seconds);
    expect((slice.from, slice.to), (0, 1000 * frame().length));
  });

  test('goes on past a tag halfway, as in files made of parts', () async {
    final map = (await read([...frames(500), ...tag(3000), ...frames(500)]))!;
    expect(map.seconds, closeTo(1000 * perFrame, 0.001));
  });

  test('finds the silences without decoding', () async {
    final map = (await read([
      ...frames(100, volume: 170),
      ...frames(20, volume: 130),
      ...frames(100, volume: 170),
      ...frames(3),
      ...frames(100, volume: 170),
      ...frames(10),
    ]))!;
    expect(map.volumes[50], 170);
    final silences = map.silences();
    expect(silences, hasLength(2));
    expect(silences.first.start, closeTo(100 * perFrame, 0.001));
    expect(silences.first.end, closeTo(120 * perFrame, 0.001));
    expect(silences.last.end, closeTo(map.seconds, 0.001));
  });

  test('sees a varying bit rate', () async {
    final map = (await read([
      for (var i = 0; i < 300; i++) ...frame(rate: i.isEven ? 9 : 11),
    ]))!;
    expect(map.constantBitRate, isFalse);
  });

  test('something else is not an MP3', () async {
    expect(await read(List.filled(400000, 7)), isNull);
    expect(await read(const []), isNull);
  });

  test('a frame cut off at the end does no harm', () async {
    final bytes = frames(100);
    final map = (await read(bytes.sublist(0, bytes.length - 50)))!;
    expect(map.end, bytes.length - 50);
  });
}
