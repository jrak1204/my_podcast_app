import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/ad_finder.dart';
import 'package:podcast_app/ad_rules.dart';
import 'package:podcast_app/groq.dart';

import 'mp3_cutter_test.dart' show frame, frames;

/// Pretends each second of audio holds one word: its own number. Seconds in
/// [silent] are only heard in short clips, like the speech Groq leaves out.
class FakeService implements AdService {
  FakeService({this.silent = const {}, this.answer = '{"ads":[]}'});

  final Set<int> silent;
  String answer;
  int texts = 0;
  int questions = 0;
  Object? failAt;
  final asked = <String>[];

  @override
  Future<List<Word>> transcribe(
    File file,
    int from,
    int to,
    String type,
  ) async {
    texts++;
    if (texts == failAt) throw const GroqWait(Duration(seconds: 5));
    const perSecond = 417 / (1152 / 44100); // frames without padding
    final start = from / perSecond, seconds = (to - from) / perSecond;
    final short = seconds < 60;
    return [
      for (var s = start.ceil(); s < start + seconds - 0.5; s++)
        if (short || !silent.contains(s))
          Word(s - start, s - start + 0.5, 'w$s.'),
    ];
  }

  @override
  Future<String> findAds(String lines) async {
    questions++;
    asked.add(lines);
    return answer;
  }
}

void main() {
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('ads'));
  tearDown(() => folder.deleteSync(recursive: true));

  File mp3(int seconds) =>
      File('${folder.path}/x.mp3')
        ..writeAsBytesSync(frames((seconds / (1152 / 44100)).ceil()));

  Future<void> nothing() async {}

  test('finds the ads, with times in the episode', () async {
    // Lines 31 to 60 are the words at 30 to 59 seconds.
    final service = FakeService(answer: '{"ads":[{"first":31,"last":60}]}');
    final ads = await AdFinder(service).find(mp3(300), AdWork(), nothing);
    expect(service.texts, 1);
    expect(ads.single.start.inMilliseconds, closeTo(30000, 60));
    expect(ads.single.end.inMilliseconds, closeTo(59500, 60));
  });

  test('sends a silent stretch again, and puts it in its place', () async {
    final service = FakeService(silent: {for (var s = 100; s < 125; s++) s});
    await AdFinder(service).find(mp3(300), AdWork(), nothing);
    expect(service.texts, 2);
    expect(service.asked.single, contains('w99.\n101|w100.\n102|w101.'));
  });

  test('carries on after a stop without asking anything twice', () async {
    final service = FakeService(
      silent: {for (var s = 100; s < 125; s++) s},
      answer: '{"ads":[{"first":1,"last":20}]}',
    )..failAt = 2;
    var saved = '';
    final work = AdWork();
    Future<void> save() async => saved = work.encode();
    final finder = AdFinder(service);
    await expectLater(
      finder.find(mp3(300), work, save),
      throwsA(isA<GroqWait>()),
    );
    expect(service.texts, 2);

    // As after a restart: only what was saved is left.
    final ads = await finder.find(mp3(300), AdWork.decode(saved), nothing);
    expect(service.texts, 3);
    expect(service.questions, 1);
    expect(ads, hasLength(1));
  });

  test('a broken answer is an error and is not kept', () async {
    final service = FakeService(answer: 'sorry');
    final work = AdWork();
    await expectLater(
      AdFinder(service).find(mp3(60), work, nothing),
      throwsFormatException,
    );
    service.answer = '{"ads":[]}';
    expect(await AdFinder(service).find(mp3(60), work, nothing), isEmpty);
    expect(service.texts, 1);
  });

  test('says when a file cannot be checked', () async {
    final varying = File('${folder.path}/v.mp3')
      ..writeAsBytesSync([
        for (var i = 0; i < 300; i++) ...frame(rate: i.isEven ? 9 : 11),
      ]);
    final odd = File('${folder.path}/v.xyz')..writeAsStringSync('hello');
    final big = File('${folder.path}/v.m4a')
      ..writeAsBytesSync(List.filled(GroqModels.maxUpload + 1, 0));
    final service = FakeService();
    for (final file in [varying, odd, big]) {
      await expectLater(
        AdFinder(service).find(file, AdWork(), nothing),
        throwsA(isA<CannotCheck>()),
      );
    }
    expect(service.texts, 0);
  });

  test('a small file of another type is sent whole', () async {
    final file = File('${folder.path}/v.m4a')
      ..writeAsBytesSync(List.filled(160000, 0));
    final service = FakeService();
    expect(await AdFinder(service).find(file, AdWork(), nothing), isEmpty);
    expect((service.texts, service.questions), (1, 1));
  });

  test('saved work that cannot be read is a fresh start', () {
    expect(AdWork.decode('{"texts":3}').encode(), AdWork().encode());
  });
}
