import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ad_checks_store.dart';
import 'ad_finder.dart';
import 'ad_rules.dart';
import 'download_manager.dart';
import 'download_settings.dart';
import 'downloads_store.dart';
import 'groq.dart';
import 'groq_key.dart';
import 'network.dart';
import 'player_service.dart';
import 'shows_store.dart';

/// Why checks are standing still.
enum AdCheckPause { none, noKey, keyRefused, noWifi, groqLimit }

/// What the checker needs from the rest of the app. Tests pass their own.
class AdCheckerWorld {
  const AdCheckerWorld();

  /// The downloads that should be checked, first one first: finished
  /// downloads, not played yet, of shows with ad skipping on.
  Future<List<String>> wanted() async {
    final shows = await this.shows();
    final player = PlayerService.instance;
    final current = player.current?.episodeId;
    final records = [
      for (final r in DownloadManager.instance.records)
        if (r.status == DownloadStatus.downloaded &&
            shows.contains(r.feedUrl) &&
            (r.episodeId == current ||
                !(player.positionFor(r.episodeId)?.finished ?? false)))
          r,
    ];
    final epoch = DateTime.fromMillisecondsSinceEpoch(0);
    records.sort((a, b) {
      if (a.episodeId == current) return -1;
      if (b.episodeId == current) return 1;
      return (a.downloadedAt ?? epoch).compareTo(b.downloadedAt ?? epoch);
    });
    return [for (final r in records) r.episodeId];
  }

  /// The shows with ad skipping on.
  Future<Set<String>> shows() async => {
    for (final show in await ShowsStore.all())
      if (show.skipAds) show.feedUrl,
  };

  DateTime now() => DateTime.now();

  Future<String?> fileOf(String episodeId) =>
      DownloadManager.instance.localFileFor(episodeId);

  /// Null without a key that works.
  AdService? service() {
    final key = GroqKey.instance;
    return key.value == null || key.refused ? null : Groq(key.value!);
  }

  AdCheckPause get keyPause =>
      GroqKey.instance.refused ? AdCheckPause.keyRefused : AdCheckPause.noKey;

  void keyRefused() => GroqKey.instance.markRefused();

  /// Whether audio may be sent now: over Wi-Fi, or any network if mobile data
  /// is allowed.
  Future<bool> mayUpload() async {
    if (!await isOnWifi() && !DownloadSettings.instance.mobileData) {
      return false;
    }
    return hasNetwork();
  }

  Future<List<AdCheck>> load() => AdChecksStore.all();
  Future<bool> save(AdCheck check) => AdChecksStore.save(check);
  Future<String?> work(String episodeId) => AdChecksStore.work(episodeId);
  Future<void> saveWork(String episodeId, String work) =>
      AdChecksStore.saveWork(episodeId, work);
}

/// Checks downloads for ads, one at a time, while the app is open or playing.
/// One shared instance (`AdChecker.instance`).
class AdChecker extends ChangeNotifier {
  AdChecker(this._world);
  static final instance = AdChecker(const AdCheckerWorld());

  /// How long to wait after each failure. After the last one it has failed.
  static const _again = [
    Duration(minutes: 1),
    Duration(minutes: 5),
    Duration(minutes: 30),
  ];

  final AdCheckerWorld _world;
  final Map<String, AdCheck> _checks = {};
  final Map<String, DateTime> _notBefore = {};
  Set<String> _shows = const {};
  Set<String> _open = const {};
  DateTime? _limitUntil;
  String? _busyWith;
  var _pause = AdCheckPause.none;
  Timer? _timer;
  Future<void>? _round;
  bool _lookAgain = false;
  bool _loaded = false;

  AdCheck? checkOf(String episodeId) => _checks[episodeId];
  bool isChecking(String episodeId) => _busyWith == episodeId;
  AdCheckPause get pause => _pause;

  /// Whether this download is in line to be checked.
  bool isWaiting(String episodeId) => _open.contains(episodeId);

  /// Until when Groq's limit lasts, while [pause] says so.
  DateTime? get limitUntil => _limitUntil;

  /// The ads to skip in this download; empty if there are none, none yet, or
  /// skipping is off for the show.
  List<AdBreak> adsToSkip(String feedUrl, String episodeId) =>
      _shows.contains(feedUrl) ? _checks[episodeId]?.ads ?? const [] : const [];

  /// Call once in main(), after the downloads have been read.
  Future<void> init() async {
    try {
      for (final check in await _world.load()) {
        _checks[check.episodeId] = check;
      }
      _shows = await _world.shows();
      _loaded = true;
    } catch (e) {
      debugPrint('Could not read the ad checks: ${e.runtimeType}');
    }
    notifyListeners();
  }

  /// Looks whether there's something to check. Call it whenever that can have
  /// changed: a download finished, a switch, a key, the app came back.
  /// The answer is only for tests: when this round of checking is over.
  Future<void> look() {
    if (!_loaded) return Future.value();
    final round = _round;
    if (round != null) {
      _lookAgain = true;
      return round;
    }
    return _round = _run();
  }

  /// A download is gone or starts again, and what was found in it with it.
  void forget(String episodeId) {
    _notBefore.remove(episodeId);
    if (_checks.remove(episodeId) != null) notifyListeners();
  }

  /// Checks a download again after it failed.
  Future<void> retry(String episodeId) async {
    _notBefore.remove(episodeId);
    await _set(AdCheck(episodeId: episodeId, state: AdCheckState.waiting));
    unawaited(look());
  }

  Future<void> _run() async {
    _timer?.cancel();
    Duration? next;
    try {
      do {
        _lookAgain = false;
        next = await _runOnce();
      } while (_lookAgain || next == Duration.zero);
    } catch (e) {
      debugPrint('Checking for ads stopped: ${e.runtimeType}');
      next = const Duration(minutes: 5);
    } finally {
      _round = null;
    }
    if (next != null) _timer = Timer(next, look);
  }

  void _setPause(AdCheckPause pause) {
    if (pause == _pause) return;
    _pause = pause;
    notifyListeners();
  }

  /// Does one check. Returns when to look again: zero for right away, null
  /// when nothing is left.
  Future<Duration?> _runOnce() async {
    final shows = await _world.shows();
    if (!setEquals(shows, _shows)) {
      _shows = shows;
      notifyListeners();
    }
    final open = <String>[];
    for (final id in await _world.wanted()) {
      final check = _checks[id];
      if (check == null) {
        await _set(AdCheck(episodeId: id, state: AdCheckState.waiting));
      }
      if (_checks[id]?.state == AdCheckState.waiting) open.add(id);
    }
    if (!setEquals(_open, open.toSet())) {
      _open = open.toSet();
      notifyListeners();
    }
    if (open.isEmpty) {
      _setPause(AdCheckPause.none);
      return null;
    }
    final service = _world.service();
    if (service == null) {
      // A new key calls look() again.
      _setPause(_world.keyPause);
      return null;
    }
    final now = _world.now();
    final limit = _limitUntil;
    if (limit != null && limit.isAfter(now)) {
      _setPause(AdCheckPause.groqLimit);
      return limit.difference(now);
    }
    if (!await _world.mayUpload()) {
      _setPause(AdCheckPause.noWifi);
      return const Duration(minutes: 1);
    }
    _setPause(AdCheckPause.none);

    final ready = open
        .where((id) => !(_notBefore[id]?.isAfter(now) ?? false))
        .firstOrNull;
    if (ready == null) {
      final first = open
          .map((id) => _notBefore[id]!)
          .reduce((a, b) => a.isBefore(b) ? a : b);
      return first.difference(now);
    }
    await _check(ready, service);
    return Duration.zero;
  }

  Future<void> _check(String id, AdService service) async {
    final before = _checks[id]!;
    _busyWith = id;
    notifyListeners();
    // Deleted, or downloaded again, while this was going on: _checks then
    // holds nothing or something else, and this result is for another file.
    bool gone() => !identical(_checks[id], before);
    try {
      final path = await _world.fileOf(id);
      if (path == null) throw const CannotCheck('no file');
      final work = AdWork.decode(await _world.work(id));
      final ads = await AdFinder(service).find(File(path), work, () async {
        if (gone()) throw const _Gone();
        await _world.saveWork(id, work.encode());
      });
      if (gone()) return;
      debugPrint('Ad check: ${ads.length} breaks');
      await _set(AdCheck(episodeId: id, state: AdCheckState.done, ads: ads));
    } on _Gone {
      return;
    } on CannotCheck catch (e) {
      debugPrint('Ad check: ${e.why}');
      if (gone()) return;
      await _set(AdCheck(episodeId: id, state: AdCheckState.unsupported));
    } on GroqWait catch (e) {
      debugPrint('Ad check: Groq says to wait ${e.time.inSeconds} s');
      _limitUntil = _world.now().add(e.time);
    } on GroqKeyRefused {
      _world.keyRefused();
    } catch (e) {
      // Only what kind of error: the message could hold part of a request.
      debugPrint('Ad check failed: ${e is GroqError ? e : e.runtimeType}');
      if (gone()) return;
      // Lost the network: that is waiting, not failing.
      if (!await _world.mayUpload()) return;
      final failures = before.failures + 1;
      final failed = failures > _again.length;
      if (!failed) _notBefore[id] = _world.now().add(_again[failures - 1]);
      if (gone()) return;
      await _set(
        AdCheck(
          episodeId: id,
          state: failed ? AdCheckState.failed : AdCheckState.waiting,
          failures: failed ? 0 : failures,
        ),
      );
    } finally {
      _busyWith = null;
      notifyListeners();
    }
  }

  Future<void> _set(AdCheck check) async {
    _checks[check.episodeId] = check;
    if (!await _world.save(check) &&
        identical(_checks[check.episodeId], check)) {
      _checks.remove(check.episodeId);
    }
    notifyListeners();
  }
}

class _Gone implements Exception {
  const _Gone();
}

/// Whether the network in use is one without a data limit, such as Wi-Fi.
/// When Android can't say, no: better to wait than to use up mobile data.
Future<bool> isOnWifi() async {
  try {
    return await const MethodChannel('serious_podcasts/network')
            .invokeMethod<bool>('isUnmetered') ??
        false;
  } catch (e) {
    debugPrint('Could not ask about the network: ${e.runtimeType}');
    return false;
  }
}

/// The few words about ads in an episode's small line; null if there's
/// nothing to say.
String? adNote(String episodeId) {
  final checker = AdChecker.instance;
  if (checker.isChecking(episodeId)) return 'Checking for ads';
  final check = checker.checkOf(episodeId);
  return switch (check?.state) {
    null => null,
    AdCheckState.waiting =>
      checker.isWaiting(episodeId) ? 'Waiting to check for ads' : null,
    AdCheckState.failed => "Couldn't check for ads",
    AdCheckState.unsupported => "Can't check this one for ads",
    AdCheckState.done => switch (check!.ads.length) {
      0 => 'No ads found',
      1 => '1 ad break',
      final n => '$n ad breaks',
    },
  };
}

/// Whether checking this download failed, and it can be tried again.
bool canCheckAgain(String episodeId) =>
    AdChecker.instance.checkOf(episodeId)?.state == AdCheckState.failed;

/// The menu line that checks a download for ads once more.
Widget checkAgainTile({required VoidCallback onTap}) => ListTile(
  leading: const Icon(Icons.refresh),
  title: const Text('Check for ads again'),
  onTap: onTap,
);
