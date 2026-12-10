import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:podcast_search/podcast_search.dart';

import 'download_manager.dart';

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
    // The notification's Stop button (or swiping it away) leaves the player
    // idle: clear the mini bar then too.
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

  /// just_audio_background allows only one player in the whole app.
  final AudioPlayer player = AudioPlayer();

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
    final mediaItem = MediaItem(
      id: id,
      title: episode.title,
      album: showTitle,
      artUri: _artUri(podcast.image),
    );
    _loading = true;
    try {
      final localPath = await DownloadManager.instance.localFileFor(id);
      if (localPath != null) {
        await player.setFilePath(localPath, tag: mediaItem);
      } else {
        await player.setUrl(url, tag: mediaItem);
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

  /// Jumps forward (positive) or back (negative), kept within the episode.
  Future<void> skip(Duration by) async {
    var target = player.position + by;
    if (target < Duration.zero) target = Duration.zero;
    final total = player.duration;
    if (total != null && target > total) target = total;
    await player.seek(target);
  }

  /// Stops playback if [episodeId] is the loaded episode (used when its
  /// download is deleted).
  Future<void> stopIfCurrent(String episodeId) async {
    if (_current?.episodeId != episodeId) return;
    await player.stop();
    _current = null;
    notifyListeners();
  }

  static Uri? _artUri(String? image) {
    if (image == null || image.isEmpty) return null;
    final uri = Uri.tryParse(image);
    return (uri != null && uri.hasScheme) ? uri : null;
  }
}
