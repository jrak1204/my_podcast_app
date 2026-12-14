import 'dart:async';

import 'package:flutter/foundation.dart';

/// What you can pick for the sleep timer.
enum SleepOption {
  minutes5('5 minutes', Duration(minutes: 5)),
  minutes15('15 minutes', Duration(minutes: 15)),
  minutes30('30 minutes', Duration(minutes: 30)),
  minutes45('45 minutes', Duration(minutes: 45)),
  minutes60('60 minutes', Duration(minutes: 60)),
  endOfEpisode('End of episode', null);

  const SleepOption(this.label, this.after);

  final String label;

  /// How long until playback pauses. Null means when the episode ends.
  final Duration? after;
}

/// Stops playback after a while, or when the episode ends. It is not saved:
/// closing the app turns it off.
class SleepTimer extends ChangeNotifier {
  SleepTimer({this._now = DateTime.now});

  static final SleepTimer instance = SleepTimer();

  final DateTime Function() _now;

  /// Pauses playback. Set by the player.
  void Function()? onTimeUp;

  SleepOption? _option;
  DateTime? _endsAt;
  Timer? _ticker;

  /// The option that is running, or null when the timer is off.
  SleepOption? get option => _option;

  /// Time until playback pauses, or null when no time is counting down.
  Duration? get timeLeft {
    final left = _endsAt?.difference(_now());
    return left == null || left > Duration.zero ? left : Duration.zero;
  }

  /// Starts with [option], replacing what was running.
  void start(SleepOption option) {
    _ticker?.cancel();
    _option = option;
    final after = option.after;
    _endsAt = after == null ? null : _now().add(after);
    // Looks at the clock every second instead of setting one long alarm,
    // because alarms stand still while the phone is in deep sleep.
    _ticker = after == null
        ? null
        : Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    notifyListeners();
  }

  void turnOff() {
    if (_option == null) return;
    _ticker?.cancel();
    _ticker = null;
    _option = null;
    _endsAt = null;
    notifyListeners();
  }

  void _tick() {
    if (timeLeft == Duration.zero) {
      turnOff();
      onTimeUp?.call();
    } else {
      notifyListeners();
    }
  }

  /// Call when playback starts. If the time ran out while paused, the timer
  /// turns off without pausing what you just started.
  void playbackStarted() {
    if (timeLeft == Duration.zero) turnOff();
  }

  /// Call when an episode ends. Returns whether to stop there.
  bool episodeEnded() {
    if (_option != SleepOption.endOfEpisode) return false;
    turnOff();
    return true;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}
