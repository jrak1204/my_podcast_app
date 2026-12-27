import 'dart:math';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import 'ad_rules.dart';
import 'episode_details_screen.dart';
import 'playback_settings.dart';
import 'player_service.dart';
import 'show_artwork.dart';
import 'sleep_button.dart';
import 'sleep_timer.dart';
import 'speed_button.dart';
import 'up_next_screen.dart';

/// The full player, opened by tapping the mini bar: titles, a seek bar with
/// elapsed and remaining time, skip back, play/pause, skip forward, speed, sleep timer and the queue.
class PlayerScreen extends StatelessWidget {
  const PlayerScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const PlayerScreen());

  /// Opens the details page of the episode in the player.
  void _openDetails(BuildContext context) {
    final service = PlayerService.instance;
    final current = service.current;
    final podcast = service.currentPodcast;
    final episode = service.currentEpisode;
    if (current == null || podcast == null || episode == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EpisodeDetailsScreen(
          podcast: podcast,
          feedUrl: current.feedUrl,
          episode: episode,
          showMiniPlayer: false,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = PlayerService.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('Now playing')),
      body: ListenableBuilder(
        listenable: service,
        builder: (context, _) {
          final current = service.current;
          if (current == null) {
            return const Center(child: Text('Nothing is playing'));
          }
          final text = Theme.of(context).textTheme;
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Shrinks when the screen is short or the title is long.
                Flexible(
                  child: LayoutBuilder(
                    builder: (context, space) => ShowArtwork(
                      url: current.artworkUrl,
                      size: min(320, space.biggest.shortestSide),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => _openDetails(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text.rich(
                      TextSpan(
                        text: '${current.title} ',
                        children: const [
                          // Shows that the title can be tapped.
                          WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: Icon(
                              Icons.info_outline,
                              size: 20,
                              semanticLabel: 'Details',
                            ),
                          ),
                        ],
                      ),
                      style: text.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  current.showTitle,
                  style: text.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                _SeekBar(player: service.player, ads: service.ads),
                const SizedBox(height: 16),
                _Controls(service: service),
                const SizedBox(height: 8),
                // Wraps onto a second line if the screen is narrow.
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  children: [
                    const SpeedButton(),
                    SleepButton(timer: SleepTimer.instance),
                    TextButton.icon(
                      icon: const Icon(Icons.queue_music),
                      label: const Text('Up next'),
                      onPressed: () =>
                          Navigator.of(context).push(UpNextScreen.route()),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Seek bar plus "elapsed" on the left and "-remaining" on the right.
/// While dragging, the bar follows the finger and seeks on release.
class _SeekBar extends StatefulWidget {
  const _SeekBar({required this.player, required this.ads});

  final AudioPlayer player;

  /// Marked on the bar: these are skipped.
  final List<AdBreak> ads;

  @override
  State<_SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<_SeekBar> {
  double? _dragMs;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Duration>(
      stream: widget.player.positionStream,
      builder: (context, snapshot) {
        final totalMs = (widget.player.duration?.inMilliseconds ?? 0)
            .toDouble();
        final positionMs =
            (_dragMs ?? (snapshot.data?.inMilliseconds ?? 0).toDouble()).clamp(
              0.0,
              totalMs > 0 ? totalMs : 0.0,
            );
        final remainingMs = (totalMs - positionMs).clamp(0.0, totalMs);
        return Column(
          children: [
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackShape: AdTrackShape(
                  totalMs > 0
                      ? [
                          for (final ad in widget.ads)
                            (
                              from: ad.start.inMilliseconds / totalMs,
                              to: ad.end.inMilliseconds / totalMs,
                            ),
                        ]
                      : const [],
                  Theme.of(context).colorScheme.tertiary,
                ),
              ),
              child: Slider(
                value: positionMs,
                max: totalMs > 0 ? totalMs : 1,
                onChanged: totalMs > 0
                    ? (v) => setState(() => _dragMs = v)
                    : null,
                onChangeEnd: (v) async {
                  await widget.player.seek(Duration(milliseconds: v.round()));
                  if (mounted) setState(() => _dragMs = null);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(formatTime(positionMs)),
                  Text('-${formatTime(remainingMs)}'),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.service});

  final PlayerService service;

  @override
  Widget build(BuildContext context) {
    final player = service.player;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip:
              'Back ${PlaybackSettings.instance.skipBack.inSeconds} seconds',
          iconSize: 40,
          icon: _SkipIcon(
            seconds: PlaybackSettings.instance.skipBack.inSeconds,
          ),
          onPressed: service.skipBack,
        ),
        const SizedBox(width: 24),
        StreamBuilder<PlayerState>(
          stream: player.playerStateStream,
          builder: (context, snapshot) {
            final state = snapshot.data;
            final processing = state?.processingState;
            final playing = state?.playing ?? false;
            if (processing == ProcessingState.loading ||
                processing == ProcessingState.buffering) {
              return const SizedBox(
                width: 72,
                height: 72,
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: CircularProgressIndicator(strokeWidth: 3),
                ),
              );
            }
            if (processing == ProcessingState.completed) {
              return IconButton.filled(
                iconSize: 48,
                icon: const Icon(Icons.replay),
                onPressed: service.handler.play,
              );
            }
            return IconButton.filled(
              tooltip: playing ? 'Pause' : 'Play',
              iconSize: 48,
              icon: Icon(playing ? Icons.pause : Icons.play_arrow),
              onPressed: playing ? player.pause : player.play,
            );
          },
        ),
        const SizedBox(width: 24),
        IconButton(
          tooltip:
              'Forward ${PlaybackSettings.instance.skipForward.inSeconds} seconds',
          iconSize: 40,
          icon: _SkipIcon(
            seconds: PlaybackSettings.instance.skipForward.inSeconds,
            forward: true,
          ),
          onPressed: service.skipForward,
        ),
      ],
    );
  }
}

/// A circular arrow with the number of seconds inside. Material only has
/// fixed 5/10/30 icons, and you can choose other times.
class _SkipIcon extends StatelessWidget {
  const _SkipIcon({required this.seconds, this.forward = false});

  final int seconds;
  final bool forward;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // The forward arrow is the back arrow mirrored.
        Transform.flip(flipX: forward, child: const Icon(Icons.replay)),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '$seconds',
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}

/// 75000 ms -> "1:15"; 3725000 ms -> "1:02:05".
String formatTime(double ms) {
  final total = Duration(milliseconds: ms.round());
  final h = total.inHours;
  final m = total.inMinutes.remainder(60);
  final s = total.inSeconds.remainder(60).toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$s' : '$m:$s';
}

/// The normal seek bar, with the ads drawn over it in [color]. The stretches
/// go from 0 (the start of the episode) to 1 (the end).
class AdTrackShape extends RoundedRectSliderTrackShape {
  const AdTrackShape(this.stretches, this.color);

  final List<({double from, double to})> stretches;
  final Color color;

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required TextDirection textDirection,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isDiscrete = false,
    bool isEnabled = false,
    double additionalActiveTrackHeight = 2,
  }) {
    super.paint(
      context,
      offset,
      parentBox: parentBox,
      sliderTheme: sliderTheme,
      enableAnimation: enableAnimation,
      textDirection: textDirection,
      thumbCenter: thumbCenter,
      secondaryOffset: secondaryOffset,
      isDiscrete: isDiscrete,
      isEnabled: isEnabled,
      additionalActiveTrackHeight: additionalActiveTrackHeight,
    );
    final bar = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );
    for (final (:from, :to) in stretches) {
      final left = bar.left + bar.width * from.clamp(0, 1);
      final right = bar.left + bar.width * to.clamp(0, 1);
      // At least wide enough to see.
      final width = max(3.0, right - left);
      context.canvas.drawRect(
        Rect.fromLTWH(min(left, bar.right - width), bar.top, width, bar.height),
        Paint()..color = color,
      );
    }
  }
}
