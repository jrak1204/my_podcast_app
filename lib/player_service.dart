import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:podcast_search/podcast_search.dart';

import 'ad_checker.dart';
import 'ad_rules.dart';
import 'ad_skipper.dart';
import 'audio_handler.dart';
import 'download_manager.dart';
import 'network.dart';
import 'next_episode.dart';
import 'playback_settings.dart';
import 'positions_store.dart';
import 'sleep_timer.dart';
import 'up_next.dart';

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
      if (d.reason != PositionDiscontinuityReason.seek) return;
      if (!_skippingAd && !_replaying) {
        _skipper.jumpedTo(d.event.updatePosition);
      }
      _savePosition();
    });
    player.positionStream.listen(_skipAdAt);
  }

  static final PlayerService instance = PlayerService._();

  static const _saveEvery = Duration(seconds: 10);

  final AudioPlayer player = AudioPlayer();

  /// Links the player to the notification and lock screen. Started in main().
  late final PodcastAudioHandler handler;

  /// Called when the episode that should follow can't be played, with its
  /// title and why. Playback has stopped. Set in main().
  void Function(String title, String reason)? onNextFailed;

  /// Called when an ad was skipped. Set in main().
  void Function()? onAdSkipped;

  final _skipper = AdSkipper();

  /// Whether the loaded episode plays from its downloaded file. The ads found
  /// belong to that file; a stream can have others.
  bool _fromFile = false;

  // Which of our own jumps is going on, as opposed to yours.
  bool _skippingAd = false;
  bool _replaying = false;

  /// The ads that are skipped in the loaded episode.
  List<AdBreak> get ads => _current == null ? const [] : _skipper.ads;

  NowPlaying? _current;

  // The loaded episode and its show, to load it again if the next one fails.
  Podcast? _podcast;
  Episode? _episode;

  // The list you were last playing from (a show's episodes), and the last
  // episode you played from it. When the queue is empty, playback carries on
  // after that one. Kept only while the app is open.
  Podcast? _list;

  /// The list's episodes in the order shown, which Play next episode goes
  /// down.
  List<Episode>? _listOrder;
  String? _listFeedUrl;
  String? _listAnchorId;

  /// Counts loads and stops, so a load can tell that something newer has
  /// replaced it.
  int _request = 0;
  bool _loading = false;
  bool _wasPlaying = false;
  Timer? _saveTimer;
  final Map<String, PositionRecord> _positions = {};

  NowPlaying? get current => _current;

  /// The loaded episode and its show, for its details page. An episode from
  /// the queue has only what the queue remembers.
  Episode? get currentEpisode => _current == null ? null : _episode;
  Podcast? get currentPodcast => _current == null ? null : _podcast;

  /// Called when an episode has played to its end and is marked played.
  /// [stillLoaded] is true when nothing plays after it, so it stays in the
  /// player. Set in main().
  void Function(String feedUrl, String episodeId, {required bool stillLoaded})?
  onEpisodeEnded;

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
      builder: () => PodcastAudioHandler(
        player,
        beforeStop: _beforeStop,
        onEnded: _onEnded,
        onReplay: _replay,
      ),
      config: const AudioServiceConfig(
        androidNotificationChannelId:
            'io.github.jrak1204.serious_podcasts.playback',
        androidNotificationChannelName: 'Playback',
        androidNotificationIcon: 'drawable/ic_notification',
        androidNotificationOngoing: false,
        androidStopForegroundOnPause: true,
      ),
    );
    SleepTimer.instance.onTimeUp = () => unawaited(player.pause());
    AdChecker.instance.addListener(_updateAds);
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

  /// The ads to skip can change while playing: a check finished, or you
  /// switched skipping on or off for this show.
  void _updateAds() {
    final current = _current;
    final ads = current == null || !_fromFile
        ? const <AdBreak>[]
        : AdChecker.instance.adsToSkip(current.feedUrl, current.episodeId);
    if (listEquals(ads, _skipper.ads)) return;
    _skipper.ads = ads;
    notifyListeners();
  }

  /// Jumps over the ad at [position], if there is one.
  Future<void> _skipAdAt(Duration position) async {
    if (_loading ||
        _skippingAd ||
        !player.playing ||
        player.processingState != ProcessingState.ready) {
      return;
    }
    final target = _skipper.skipFrom(
      position,
      // The position is looked at five times a second, and at a higher speed
      // more goes by in between.
      early: const Duration(milliseconds: 300) * player.speed,
    );
    if (target == null) return;
    final length = player.duration;
    _skippingAd = true;
    try {
      // An ad that ends the episode ends it now, so the next one follows.
      await player.seek(
        length != null && target > length - const Duration(seconds: 1)
            ? length
            : target,
      );
      onAdSkipped?.call();
    } catch (e) {
      debugPrint('Could not skip an ad: $e');
    } finally {
      _skippingAd = false;
    }
  }

  /// Back to the start after the end, past an ad that opens the episode.
  Future<void> _replay() async {
    _skipper.restart();
    _replaying = true;
    try {
      await player.seek(_skipper.skipFrom(Duration.zero) ?? Duration.zero);
    } finally {
      _replaying = false;
    }
  }

  void _onPlayerState(PlayerState state) {
    if (state.playing && !_wasPlaying) SleepTimer.instance.playbackStarted();
    _wasPlaying = state.playing;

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

    // Stopping (such as deleting the playing episode's download) leaves the
    // player idle: clear the mini bar then too.
    if (state.processingState == ProcessingState.idle &&
        !_loading &&
        _current != null) {
      _current = null;
      notifyListeners();
    }
  }

  /// An episode played to its end: mark it finished and, if there is a next
  /// one to play, start it. Returns whether one follows.
  bool _onEnded() {
    final saved = _savePosition(completed: true);
    final ended = _current;
    final next = SleepTimer.instance.episodeEnded() ? null : _whatFollows();
    if (ended != null) {
      unawaited(
        saved.then(
          (_) => onEpisodeEnded?.call(
            ended.feedUrl,
            ended.episodeId,
            stillLoaded: next == null,
          ),
        ),
      );
    }
    if (next == null) return false;
    unawaited(_playNext(next, after: saved));
    return true;
  }

  /// What should play by itself after the loaded episode, if anything: the
  /// first queued episode, otherwise the next one down the list you were
  /// playing from (if "Play next episode" is on).
  _Next? _whatFollows() {
    // Not playing: the seek bar was dragged to the end while paused.
    if (_current == null || !player.playing) return null;
    final queued = UpNext.instance.items.firstOrNull;
    if (queued != null) {
      return _Next(
        feedUrl: queued.feedUrl,
        podcast: queued.podcast,
        episode: queued.episode,
        fromList: false,
      );
    }
    final list = _list;
    final feedUrl = _listFeedUrl;
    final anchor = _listAnchorId;
    if (!PlaybackSettings.instance.playNext ||
        list == null ||
        feedUrl == null ||
        anchor == null) {
      return null;
    }
    final episode = nextEpisode(
      _listOrder ?? list.episodes,
      feedUrl: feedUrl,
      currentId: anchor,
      isPlayed: (id) => _positions[id]?.finished ?? false,
    );
    if (episode == null) return null;
    return _Next(
      feedUrl: feedUrl,
      podcast: list,
      episode: episode,
      fromList: true,
      order: _listOrder,
    );
  }

  Future<void> _playNext(_Next next, {required Future<void> after}) async {
    final ended = _current!;
    final endedEpisode = _episode!;
    final endedPodcast = _podcast!;
    final request = _request;
    await after;
    // Something else was started or stopped in the meantime.
    if (request != _request) return;
    try {
      // The player is still set to "playing", so it starts once loaded,
      // unless you pause in the meantime.
      await _load(
        feedUrl: next.feedUrl,
        podcast: next.podcast,
        episode: next.episode,
        fromList: next.fromList,
        order: next.order,
      );
    } catch (e) {
      debugPrint('Could not play the next episode: $e');
      // Stop here: nothing is skipped, so you can fix the cause.
      await player.pause();
      final id = DownloadManager.episodeIdFor(next.feedUrl, next.episode);
      onNextFailed?.call(next.episode.title, await _whyNotPlayable(id));
      // Put the one that ended back, ready to play again.
      try {
        await _load(
          feedUrl: ended.feedUrl,
          podcast: endedPodcast,
          episode: endedEpisode,
          fromList: false,
        );
      } catch (e) {
        debugPrint('Could not reload the episode that ended: $e');
      }
    }
  }

  /// The likely reason an episode couldn't be loaded.
  Future<String> _whyNotPlayable(String episodeId) async {
    final downloaded =
        await DownloadManager.instance.localFileFor(episodeId) != null;
    if (!downloaded && !await hasNetwork()) {
      return "You're offline and this episode isn't downloaded. Connect to "
          'the internet, or download it first.';
    }
    return "Its audio couldn't be loaded. Try again later.";
  }

  /// Saves the position, then forgets the episode before the player stops.
  /// Once stopped, the player reports an older position, and saving that
  /// would overwrite the right one.
  Future<void> _beforeStop() async {
    _request++;
    final saved = _savePosition();
    _loading = false;
    _current = null;
    notifyListeners();
    await saved;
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
  /// Throws if the episode cannot be played. [order] is the show's list as
  /// shown (sorted), which Play next episode goes down; the feed's order if
  /// not given.
  Future<void> play({
    required String feedUrl,
    required Podcast podcast,
    required Episode episode,
    List<Episode>? order,
  }) async {
    final loaded = await _load(
      feedUrl: feedUrl,
      podcast: podcast,
      episode: episode,
      fromList: true,
      order: order,
    );
    if (loaded) unawaited(player.play());
  }

  /// Plays a queued episode now. It leaves the queue once it has loaded.
  /// Throws if it can't be played; it then stays in the queue.
  Future<void> playQueued(QueuedEpisode item) async {
    final loaded = await _load(
      feedUrl: item.feedUrl,
      podcast: item.podcast,
      episode: item.episode,
      fromList: false,
    );
    if (loaded) unawaited(player.play());
  }

  /// Loads [episode] at the position where it should start. Returns false if
  /// something newer replaced it while loading. Throws if it can't be loaded.
  ///
  /// [fromList]: started from a show's episode list, which then becomes the
  /// list to carry on down when the queue is empty.
  Future<bool> _load({
    required String feedUrl,
    required Podcast podcast,
    required Episode episode,
    required bool fromList,
    List<Episode>? order,
  }) async {
    final url = episode.contentUrl;
    if (url == null || url.isEmpty) {
      throw StateError('This episode has no audio');
    }
    final request = ++_request;
    // Remember where the previous episode was before replacing it.
    await _savePosition();
    if (request != _request) return false;

    final id = DownloadManager.episodeIdFor(feedUrl, episode);
    final showTitle = podcast.title ?? feedUrl;
    _current = NowPlaying(
      episodeId: id,
      feedUrl: feedUrl,
      title: episode.title,
      showTitle: showTitle,
      artworkUrl: podcast.image,
    );
    _podcast = podcast;
    _episode = episode;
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
      var start = (await PositionsStore.find(id))?.resumeAt;
      if (request != _request) return false;
      _fromFile = localPath != null;
      _skipper
        ..restart()
        ..ads = const [];
      _updateAds();
      // An ad right where it starts is skipped before there's any sound, also
      // when this episode follows another one by itself.
      final afterAd = _skipper.skipFrom(start ?? Duration.zero);
      if (afterAd != null) start = afterAd;
      Future<Duration?> load() => localPath != null
          ? player.setFilePath(localPath, initialPosition: start)
          : player.setUrl(url, initialPosition: start);
      Duration? length;
      try {
        length = await load();
      } on PlayerInterruptedException {
        if (request != _request) return false;
        // Two quick taps while the player is still starting up cancel both
        // loads, also the newest. Reset the player and try that one again.
        await player.stop();
        if (request != _request) return false;
        length = await load();
      }
      if (request != _request) return false;
      if (afterAd != null) onAdSkipped?.call();
      // Once loaded we know the length, which the lock-screen seek bar needs.
      if (length != null) {
        mediaItem = mediaItem.copyWith(duration: length);
        handler.setNowPlaying(mediaItem);
      }
      if (fromList) {
        _list = podcast;
        _listOrder = order ?? podcast.episodes;
        _listFeedUrl = feedUrl;
        _listAnchorId = id;
      }
      // Started, so it leaves the queue (however it was started).
      if (UpNext.instance.items.any((q) => q.episodeId == id)) {
        unawaited(
          UpNext.instance.remove(id).catchError((Object e) {
            debugPrint('Could not save the queue: $e');
          }),
        );
      }
      return true;
    } catch (e) {
      // Interrupted by something newer, which is in charge now.
      if (request != _request) return false;
      _current = null;
      notifyListeners();
      rethrow;
    } finally {
      if (request == _request) _loading = false;
    }
  }

  /// Back by your skip-back time.
  Future<void> skipBack() => handler.skip(-PlaybackSettings.instance.skipBack);

  /// Forward by your skip-forward time.
  Future<void> skipForward() =>
      handler.skip(PlaybackSettings.instance.skipForward);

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

/// An episode to play next, and where it came from.
class _Next {
  const _Next({
    required this.feedUrl,
    required this.podcast,
    required this.episode,
    required this.fromList,
    this.order,
  });

  final String feedUrl;
  final Podcast podcast;
  final Episode episode;
  final bool fromList;
  final List<Episode>? order;
}
