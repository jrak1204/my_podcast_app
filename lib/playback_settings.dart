import 'package:flutter/foundation.dart';

import 'settings_store.dart';

/// Your playback choices, kept between app starts. Everything that skips
/// reads its times from here: the full player, the notification, the lock
/// screen and headset buttons.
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

  static const defaultSkipBack = Duration(seconds: 15);
  static const defaultSkipForward = Duration(seconds: 30);

  // Names in the settings table.
  static const skipBackName = 'skip_back_seconds';
  static const skipForwardName = 'skip_forward_seconds';

  Duration _skipBack = defaultSkipBack;
  Duration _skipForward = defaultSkipForward;

  Duration get skipBack => _skipBack;
  Duration get skipForward => _skipForward;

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
    notifyListeners();
  }

  /// A saved skip time, or null if it is not one you can pick.
  static Duration? parseSkip(String? value) {
    final seconds = int.tryParse(value ?? '');
    if (seconds == null) return null;
    final skip = Duration(seconds: seconds);
    return skipChoices.contains(skip) ? skip : null;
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
}
