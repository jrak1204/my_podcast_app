import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

import 'playback_settings.dart';

/// Connects our player to Android's media system: the notification, the lock
/// screen and headset buttons. Android sends button presses here, and we tell
/// Android what is playing and which buttons to show.
/// (Think of it as a small adapter class between our player and the OS.)
class PodcastAudioHandler extends BaseAudioHandler with SeekHandler {
  PodcastAudioHandler(this._player, {this.beforeStop, this.onEnded, this.onReplay}) {
    // Every change in the player is passed on to Android.
    _player.playbackEventStream.listen((_) => _broadcast());
    _player.playingStream.listen((_) => _broadcast());
    _player.speedStream.listen((_) => _broadcast());
  }

  final AudioPlayer _player;

  /// Runs just before stopping, while the position is still known (used to
  /// save where you stopped).
  final Future<void> Function()? beforeStop;

  /// Runs once each time an episode plays to its end. Returns whether another
  /// one follows by itself.
  final bool Function()? onEnded;

  /// Goes back to where an episode starts, to play it again.
  final Future<void> Function()? onReplay;

  ProcessingState? _lastProcessing;
  bool _anotherFollows = false;

  /// Tells Android what to show for the episode being loaded.
  void setNowPlaying(MediaItem item) => mediaItem.add(item);

  @override
  Future<void> play() async {
    // Play after the end means "play again from the start".
    if (_player.processingState == ProcessingState.completed) {
      await (onReplay?.call() ?? _player.seek(Duration.zero));
    }
    // Not awaited: just_audio's play() only returns when playback stops.
    unawaited(_player.play());
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> rewind() => skip(-PlaybackSettings.instance.skipBack);

  @override
  Future<void> fastForward() => skip(PlaybackSettings.instance.skipForward);

  @override
  Future<void> stop() async {
    await beforeStop?.call();
    await _player.stop();
    mediaItem.add(null);
    await super.stop();
  }

  /// Jumps forward (positive) or back (negative), kept within the episode.
  Future<void> skip(Duration by) async {
    var target = _player.position + by;
    if (target < Duration.zero) target = Duration.zero;
    final total = _player.duration;
    if (total != null && target > total) target = total;
    await _player.seek(target);
  }

  void _broadcast() {
    final ended = _player.processingState == ProcessingState.completed;
    if (ended && _lastProcessing != ProcessingState.completed) {
      _lastProcessing = ProcessingState.completed;
      _anotherFollows = onEnded?.call() ?? false;
    }
    _lastProcessing = _player.processingState;

    // just_audio still says "playing" after the end; tell Android it stopped,
    // so the notification shows play instead of pause. Not when another
    // episode follows: with the screen off, Android may not let an app that
    // stopped start playing again.
    final playing = _player.playing && (!ended || _anotherFollows);
    playbackState.add(PlaybackState(
      controls: [
        MediaControl.rewind,
        if (playing) MediaControl.pause else MediaControl.play,
        MediaControl.fastForward,
      ],
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
      },
      androidCompactActionIndices: const [0, 1, 2],
      processingState: const {
        ProcessingState.idle: AudioProcessingState.idle,
        ProcessingState.loading: AudioProcessingState.loading,
        ProcessingState.buffering: AudioProcessingState.buffering,
        ProcessingState.ready: AudioProcessingState.ready,
        ProcessingState.completed: AudioProcessingState.completed,
      }[_player.processingState]!,
      playing: playing,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
    ));
  }
}
