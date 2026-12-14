import 'package:flutter/foundation.dart';

import 'settings_store.dart';

/// Your playback choices, kept between app starts. Everything that skips
/// reads its times from here: the full player, the notification, the lock
/// screen and headset buttons. The player follows [speed] and [playNext].
class PlaybackSettings extends ChangeNotifier {
  PlaybackSettings._();

  static final PlaybackSettings instance = PlaybackSettings._();

  /// The skip times you can pick from.
  static const skipChoices = [
    Duration(seconds: 5),
    Duration(seconds: 10),
    Duration(seconds: 15),
    Duration(seconds: 20),
    Duration(seconds: 30),
    Duration(seconds: 45),
    Duration(seconds: 60),
  ];

  /// The speeds you can pick from, where 1 is normal.
  static const speedChoices = [0.8, 1.0, 1.2, 1.5, 1.75, 2.0, 2.5];

  static const defaultSkipBack = Duration(seconds: 15);
  static const defaultSkipForward = Duration(seconds: 30);

  static const defaultSpeed = 1.0;

  // Names in the settings table.
  static const skipBackName = 'skip_back_seconds';
  static const skipForwardName = 'skip_forward_seconds';
  static const speedName = 'speed';
  static const playNextName = 'play_next_episode';

  Duration _skipBack = defaultSkipBack;
  Duration _skipForward = defaultSkipForward;
  double _speed = defaultSpeed;
  bool _playNext = true;

  Duration get skipBack => _skipBack;
  Duration get skipForward => _skipForward;
  double get speed => _speed;

  /// Whether the next episode starts by itself when one ends.
  bool get playNext => _playNext;

  /// Reads the saved choices. Call once in main(), before the first screen.
  /// Anything missing or unreadable gets its default.
  Future<void> load() async {
    var saved = <String, String>{};
    try {
      saved = await SettingsStore.all();
    } catch (e) {
      debugPrint('Could not read settings: $e');
    }
    _skipBack = parseSkip(saved[skipBackName]) ?? defaultSkipBack;
    _skipForward = parseSkip(saved[skipForwardName]) ?? defaultSkipForward;
    _speed = parseSpeed(saved[speedName]) ?? defaultSpeed;
    _playNext = saved[playNextName] != 'false';
    notifyListeners();
  }

  /// A saved skip time, or null if it is not one you can pick.
  static Duration? parseSkip(String? value) {
    final seconds = int.tryParse(value ?? '');
    if (seconds == null) return null;
    final skip = Duration(seconds: seconds);
    return skipChoices.contains(skip) ? skip : null;
  }

  /// A saved speed, or null if it is not one you can pick.
  static double? parseSpeed(String? value) {
    final speed = double.tryParse(value ?? '');
    return speedChoices.contains(speed) ? speed : null;
  }

  // The setters apply the choice straight away, then save it. They throw if
  // it could not be saved; the choice then lasts until the app is closed.

  Future<void> setSkipBack(Duration time) {
    _skipBack = time;
    notifyListeners();
    return SettingsStore.save(skipBackName, '${time.inSeconds}');
  }

  Future<void> setSkipForward(Duration time) {
    _skipForward = time;
    notifyListeners();
    return SettingsStore.save(skipForwardName, '${time.inSeconds}');
  }

  Future<void> setSpeed(double speed) {
    _speed = speed;
    notifyListeners();
    return SettingsStore.save(speedName, '$speed');
  }

  Future<void> setPlayNext(bool on) {
    _playNext = on;
    notifyListeners();
    return SettingsStore.save(playNextName, '$on');
  }
}
