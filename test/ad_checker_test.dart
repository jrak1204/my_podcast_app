import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/ad_checker.dart';
import 'package:podcast_app/ad_checks_store.dart';
import 'package:podcast_app/ad_rules.dart';
import 'package:podcast_app/groq.dart';

import 'mp3_cutter_test.dart' show frames;

/// The rest of the app, pretended: no database, network or Groq.
class FakeWorld extends AdCheckerWorld implements AdService {
  FakeWorld(this.path);

  final String path;
  List<String> downloads = [];
  Set<String> switchedOn = {'feed'};
  bool hasKey = true;
  bool refused = false;
  bool wifi = true;
  DateTime time = DateTime(2026);
  final saved = <String, AdCheck>{};
  final works = <String, String>{};
  final asked = <String>[];

  /// What Groq does when asked for ads: answers, or throws the error.
  Object Function() answer = () => '{"ads":[{"first":1,"last":30}]}';
  int texts = 0;

  @override
  Future<List<String>> wanted() async =>
      switchedOn.isEmpty ? [] : [...downloads];
  @override
  Future<Set<String>> shows() async => {...switchedOn};
  @override
  DateTime now() => time;
  @override
  Future<String?> fileOf(String id) async {
    asked.add(id);
    return path;
  }

  @override
  AdService? service() => hasKey && !refused ? this : null;
  @override
  AdCheckPause get keyPause =>
      refused ? AdCheckPause.keyRefused : AdCheckPause.noKey;
  @override
  void keyRefused() => refused = true;
  @override
  Future<bool> mayUpload() async => wifi;
  @override
  Future<List<AdCheck>> load() async => [...saved.values];
  @override
  Future<bool> save(AdCheck check) async {
    if (!downloads.contains(check.episodeId)) return false;
    saved[check.episodeId] = check;
    if (check.state == AdCheckState.done) works.remove(check.episodeId);
    return true;
  }

  @override
  Future<String?> work(String id) async => works[id];
  @override
  Future<void> saveWork(String id, String work) async => works[id] = work;

  @override
  Future<List<Word>> transcribe(File f, int from, int to, String type) async {
    texts++;
    return [for (var i = 0; i < 60; i++) Word(i + 0.0, i + 0.5, 'w$i.')];
  }

  @override
  Future<String> findAds(String lines) async {
    final result = answer();
    if (result is String) return result;
    throw result;
  }
}

void main() {
  late Directory folder;
  late FakeWorld world;
  late AdChecker checker;

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('checks');
    final file = File('${folder.path}/x.mp3')..writeAsBytesSync(frames(2297));
    world = FakeWorld(file.path);
    checker = AdChecker(world);
    await checker.init();
    addTearDown(() {
      checker.dispose();
      folder.deleteSync(recursive: true);
    });
  });

  AdCheckState? state(String id) => checker.checkOf(id)?.state;

  test('checks each download once, in order', () async {
    world.downloads = ['a', 'b'];
    await checker.look();
    expect(world.asked, ['a', 'b']);
    expect((state('a'), state('b')), (AdCheckState.done, AdCheckState.done));
    expect(world.saved['a']!.ads, hasLength(1));
    await checker.look();
    expect(world.asked, ['a', 'b']);
  });

  test('ads are only skipped while the show is switched on', () async {
    world.downloads = ['a'];
    await checker.look();
    expect(checker.adsToSkip('feed', 'a'), hasLength(1));
    expect(checker.adsToSkip('other', 'a'), isEmpty);
    world.switchedOn = {};
    await checker.look();
    expect(checker.adsToSkip('feed', 'a'), isEmpty);
  });

  test('without a key it waits, and says so', () async {
    world
      ..downloads = ['a']
      ..hasKey = false;
    await checker.look();
    expect(checker.pause, AdCheckPause.noKey);
    expect(checker.isWaiting('a'), isTrue);
    world.hasKey = true;
    await checker.look();
    expect(checker.pause, AdCheckPause.none);
    expect(state('a'), AdCheckState.done);
  });

  test('sends nothing without Wi-Fi', () async {
    world
      ..downloads = ['a']
      ..wifi = false;
    await checker.look();
    expect(checker.pause, AdCheckPause.noWifi);
    expect(world.texts, 0);
  });

  test('waits as long as Groq says, then goes on where it was', () async {
    world
      ..downloads = ['a', 'b']
      ..answer = () => const GroqWait(Duration(minutes: 8));
    await checker.look();
    expect(checker.pause, AdCheckPause.groqLimit);
    expect(state('a'), AdCheckState.waiting);
    expect(world.asked, ['a']);

    world.time = world.time.add(const Duration(minutes: 7));
    await checker.look();
    expect(world.asked, ['a']);

    world
      ..time = world.time.add(const Duration(minutes: 2))
      ..answer = () => '{"ads":[]}';
    await checker.look();
    expect(state('a'), AdCheckState.done);
    // The text of a was kept: only b still had to be sent.
    expect(world.texts, 2);
  });

  test('a refused key stops everything until there is a new one', () async {
    world
      ..downloads = ['a', 'b']
      ..answer = () => const GroqKeyRefused();
    await checker.look();
    expect(checker.pause, AdCheckPause.keyRefused);
    expect(world.asked, ['a']);
    expect(state('a'), AdCheckState.waiting);
  });

  test('other errors: three more tries, then failed, then by hand', () async {
    world
      ..downloads = ['a']
      ..answer = () => const GroqError(503);
    for (final minutes in [0, 1, 5, 30]) {
      world.time = world.time.add(Duration(minutes: minutes, seconds: 1));
      expect(state('a'), isNot(AdCheckState.failed));
      await checker.look();
    }
    expect(world.asked, hasLength(4));
    expect(state('a'), AdCheckState.failed);
    world.answer = () => '{"ads":[]}';
    await checker.retry('a');
    await checker.look();
    expect(state('a'), AdCheckState.done);
  });

  test('losing the network is not a failure', () async {
    world
      ..downloads = ['a']
      ..answer = () {
        world.wifi = false;
        return const SocketException('gone');
      };
    await checker.look();
    expect(world.saved['a']!.failures, 0);
    expect(checker.pause, AdCheckPause.noWifi);
  });

  test('a download deleted during its check leaves nothing behind', () async {
    world
      ..downloads = ['a']
      ..answer = () {
        world.downloads = [];
        world.saved.clear();
        checker.forget('a');
        return '{"ads":[]}';
      };
    await checker.look();
    expect(checker.checkOf('a'), isNull);
    expect(world.saved, isEmpty);
  });

  test('carries on after a restart', () async {
    world
      ..downloads = ['a']
      ..answer = () => const GroqWait(Duration(hours: 1));
    await checker.look();
    world.answer = () => '{"ads":[]}';
    final next = AdChecker(world);
    addTearDown(next.dispose);
    await next.init();
    await next.look();
    expect(next.checkOf('a')?.state, AdCheckState.done);
    expect(world.texts, 1);
  });
}
