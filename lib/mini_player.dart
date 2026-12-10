import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import 'player_screen.dart';
import 'player_service.dart';

/// The bar at the bottom of Home and Episodes while an episode is loaded:
/// a thin progress line, the episode title and play/pause.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final service = PlayerService.instance;
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final current = service.current;
        if (current == null) return const SizedBox.shrink();
        return Material(
          elevation: 8,
          color: Theme.of(context).colorScheme.secondaryContainer,
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ProgressLine(player: service.player),
                InkWell(
                  // Tapping the bar (not play/pause) opens the full player.
                  onTap: () => Navigator.of(context).push(PlayerScreen.route()),
                  child: SizedBox(
                    height: 64,
                    child: Row(
                      children: [
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                current.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                current.showTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        _PlayPauseButton(player: service.player),
                        const SizedBox(width: 8),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ProgressLine extends StatelessWidget {
  const _ProgressLine({required this.player});

  final AudioPlayer player;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Duration>(
      stream: player.positionStream,
      builder: (context, snapshot) {
        final total = player.duration?.inMilliseconds ?? 0;
        final position = snapshot.data?.inMilliseconds ?? 0;
        final value = total > 0 ? (position / total).clamp(0.0, 1.0) : 0.0;
        return LinearProgressIndicator(value: value, minHeight: 2);
      },
    );
  }
}

class _PlayPauseButton extends StatelessWidget {
  const _PlayPauseButton({required this.player});

  final AudioPlayer player;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<PlayerState>(
      stream: player.playerStateStream,
      builder: (context, snapshot) {
        final state = snapshot.data;
        final processing = state?.processingState;
        final playing = state?.playing ?? false;

        if (processing == ProcessingState.loading ||
            processing == ProcessingState.buffering) {
          return const Padding(
            padding: EdgeInsets.all(12),
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        }
        if (processing == ProcessingState.completed) {
          return IconButton(
            icon: const Icon(Icons.replay),
            onPressed: () async {
              await player.seek(Duration.zero);
              player.play();
            },
          );
        }
        return IconButton(
          icon: Icon(playing ? Icons.pause : Icons.play_arrow),
          onPressed: playing ? player.pause : player.play,
        );
      },
    );
  }
}
