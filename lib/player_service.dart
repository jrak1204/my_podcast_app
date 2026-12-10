import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:podcast_search/podcast_search.dart';

import 'audio_handler.dart';
import 'download_manager.dart';
import 'playback_settings.dart';

/// What is loaded in the player right now.
class NowPlaying {
  const NowPlaying({
    required this.episodeId,
    required this.title,
    required this.showTitle,
  });

  final String episodeId;
  final String title;
  final String showTitle;
}

/// The one app-wide audio player. Screens show it and control it, but no
/// longer create or dispose it, so playback continues across screens.
/// (Like moving state out of a page component into a shared service.)
class PlayerService extends ChangeNotifier {
  PlayerService._() {
    // The notification's Stop (or swiping it away while paused) leaves the
    // player idle: clear the mini bar then too.
    player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.idle &&
          !_loading &&
          _current != null) {
        _current = null;
        notifyListeners();
      }
    });
  }

  static final PlayerService instance = PlayerService._();

  final AudioPlayer player = AudioPlayer();

  /// Links the player to the notification and lock screen. Started in main().
  late final PodcastAudioHandler handler;

  Future<void> init() async {
    handler = await AudioService.init(
      builder: () => PodcastAudioHandler(player),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.example.podcast_app.playback',
        androidNotificationChannelName: 'Playback',
        androidNotificationOngoing: false,
        androidStopForegroundOnPause: true,
      ),
    );
  }

  NowPlaying? _current;
  bool _loading = false;

  NowPlaying? get current => _current;

  /// Plays [episode]: the saved file if downloaded, otherwise streamed.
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
    final id = DownloadManager.episodeIdFor(feedUrl, episode);
    final showTitle = podcast.title ?? feedUrl;
    _current = NowPlaying(
      episodeId: id,
      title: episode.title,
      showTitle: showTitle,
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
    } catch (e) {
      _current = null;
      notifyListeners();
      rethrow;
    } finally {
      _loading = false;
    }
    player.play();
  }

  /// Back by the user's skip-back time (15 s by default).
  Future<void> skipBack() => handler.skip(-PlaybackSettings.skipBack);

  /// Forward by the user's skip-forward time (30 s by default).
  Future<void> skipForward() => handler.skip(PlaybackSettings.skipForward);

  /// Stops playback if [episodeId] is the loaded episode (used when its
  /// download is deleted).
  Future<void> stopIfCurrent(String episodeId) async {
    if (_current?.episodeId != episodeId) return;
    await handler.stop();
    _current = null;
    notifyListeners();
  }

  static Uri? _artUri(String? image) {
    if (image == null || image.isEmpty) return null;
    final uri = Uri.tryParse(image);
    return (uri != null && uri.hasScheme) ? uri : null;
  }
}
