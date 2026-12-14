import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:podcast_search/podcast_search.dart';

import 'audio_handler.dart';
import 'download_manager.dart';
import 'playback_settings.dart';
import 'positions_store.dart';

/// What is loaded in the player right now.
class NowPlaying {
  const NowPlaying({
    required this.episodeId,
    required this.feedUrl,
    required this.title,
    required this.showTitle,
    this.artworkUrl,
  });

  final String episodeId;
  final String feedUrl;
  final String title;
  final String showTitle;
  final String? artworkUrl;
}

/// The one app-wide audio player. Screens show it and control it, but no
/// longer create or dispose it, so playback continues across screens.
/// (Like moving state out of a page component into a shared service.)
///
/// It also remembers where you stopped in each episode: saved every
/// 10 seconds while playing, and on pause, seek, skip, stop and switching.
class PlayerService extends ChangeNotifier {
  PlayerService._() {
    player.playerStateStream.listen(_onPlayerState);
    // Seeks from anywhere: the seek bar, skip buttons, notification.
    player.positionDiscontinuityStream.listen((d) {
      if (d.reason == PositionDiscontinuityReason.seek) _savePosition();
    });
  }

  static final PlayerService instance = PlayerService._();

  static const _saveEvery = Duration(seconds: 10);

  final AudioPlayer player = AudioPlayer();

  /// Links the player to the notification and lock screen. Started in main().
  late final PodcastAudioHandler handler;

  NowPlaying? _current;
  bool _loading = false;
  Timer? _saveTimer;
  ProcessingState? _lastProcessing;
  final Map<String, PositionRecord> _positions = {};

  NowPlaying? get current => _current;

  /// The saved position for an episode, if it has been started.
  PositionRecord? positionFor(String episodeId) => _positions[episodeId];

  /// Plays at the speed you chose. The player keeps it for later episodes.
  Future<void> _applySpeed() async {
    final speed = PlaybackSettings.instance.speed;
    if (player.speed == speed) return;
    try {
      await player.setSpeed(speed);
    } catch (e) {
      debugPrint('Could not change the speed: $e');
    }
  }

  Future<void> init() async {
    handler = await AudioService.init(
      builder: () => PodcastAudioHandler(player, beforeStop: _beforeStop),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.example.podcast_app.playback',
        androidNotificationChannelName: 'Playback',
        androidNotificationOngoing: false,
        androidStopForegroundOnPause: true,
      ),
    );
    PlaybackSettings.instance.addListener(_applySpeed);
    await _applySpeed();
    try {
      for (final p in await PositionsStore.all()) {
        _positions[p.episodeId] = p;
      }
    } catch (e) {
      debugPrint('Could not read saved positions: $e');
    }
  }

  void _onPlayerState(PlayerState state) {
    // Save every 10 s while playing; save once more on pause.
    if (state.playing && state.processingState != ProcessingState.completed) {
      _saveTimer ??= Timer.periodic(_saveEvery, (_) => _savePosition());
    } else if (_saveTimer != null) {
      _saveTimer!.cancel();
      _saveTimer = null;
      if (state.processingState != ProcessingState.completed) {
        _savePosition();
      }
    }

    // Played to the end: finished (saved once, not on every later event).
    if (state.processingState == ProcessingState.completed &&
        _lastProcessing != ProcessingState.completed) {
      _savePosition(completed: true);
    }
    _lastProcessing = state.processingState;

    // Stopping (such as deleting the playing episode's download) leaves the
    // player idle: clear the mini bar then too.
    if (state.processingState == ProcessingState.idle &&
        !_loading &&
        _current != null) {
      _current = null;
      notifyListeners();
    }
  }

  /// Saves the position, then forgets the episode before the player stops.
  /// Once stopped, the player reports an older position, and saving that
  /// would overwrite the right one.
  Future<void> _beforeStop() async {
    await _savePosition();
    _current = null;
    notifyListeners();
  }

  /// Saves where the loaded episode is now.
  Future<void> _savePosition({bool completed = false}) async {
    final current = _current;
    if (current == null || _loading) return;
    final length = player.duration;
    final position = completed && length != null ? length : player.position;
    try {
      _positions[current.episodeId] = await PositionsStore.save(
        episodeId: current.episodeId,
        position: position,
        length: length,
        completed: completed,
      );
      notifyListeners();
    } catch (e) {
      debugPrint('Could not save position: $e');
    }
  }

  /// Plays [episode] from where you stopped (or from the start if new or
  /// finished): the saved file if downloaded, otherwise streamed.
  /// Throws if the episode cannot be played.
  Future<void> play({
    required String feedUrl,
    required Podcast podcast,
    required Episode episode,
  }) async {
    final url = episode.contentUrl;
    if (url == null || url.isEmpty) {
      throw StateError('This episode has no audio');
    }
    // Remember where the previous episode was before replacing it.
    await _savePosition();

    final id = DownloadManager.episodeIdFor(feedUrl, episode);
    final showTitle = podcast.title ?? feedUrl;
    _current = NowPlaying(
      episodeId: id,
      feedUrl: feedUrl,
      title: episode.title,
      showTitle: showTitle,
      artworkUrl: podcast.image,
    );
    notifyListeners();

    // What the notification and lock screen show for this episode.
    var mediaItem = MediaItem(
      id: id,
      title: episode.title,
      album: showTitle,
      artist: showTitle,
      artUri: _artUri(podcast.image),
    );
    handler.setNowPlaying(mediaItem);
    _loading = true;
    try {
      final localPath = await DownloadManager.instance.localFileFor(id);
      final Duration? length;
      if (localPath != null) {
        length = await player.setFilePath(localPath);
      } else {
        length = await player.setUrl(url);
      }
      // Once loaded we know the length, which the lock-screen seek bar needs.
      if (length != null) {
        mediaItem = mediaItem.copyWith(duration: length);
        handler.setNowPlaying(mediaItem);
      }
      final saved = await PositionsStore.find(id);
      if (saved != null && saved.resumeAt > Duration.zero) {
        await player.seek(saved.resumeAt);
      }
    } catch (e) {
      _current = null;
      notifyListeners();
      rethrow;
    } finally {
      _loading = false;
    }
    player.play();
  }

  /// Back by your skip-back time.
  Future<void> skipBack() => handler.skip(-PlaybackSettings.instance.skipBack);

  /// Forward by your skip-forward time.
  Future<void> skipForward() => handler.skip(PlaybackSettings.instance.skipForward);

  /// Stops playback if [episodeId] is the loaded episode (used when its
  /// download is deleted).
  Future<void> stopIfCurrent(String episodeId) async {
    if (_current?.episodeId == episodeId) await handler.stop();
  }

  /// Stops playback if the loaded episode belongs to this show, downloaded or
  /// streamed (used when the show is removed).
  Future<void> stopIfFromFeed(String feedUrl) async {
    final current = _current;
    if (current == null || current.feedUrl != feedUrl) return;
    await stopIfCurrent(current.episodeId);
  }

  static Uri? _artUri(String? image) {
    if (image == null || image.isEmpty) return null;
    final uri = Uri.tryParse(image);
    return (uri != null && uri.hasScheme) ? uri : null;
  }
}
