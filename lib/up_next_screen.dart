import 'package:flutter/material.dart';

import 'mini_player.dart';
import 'player_service.dart';
import 'show_artwork.dart';
import 'up_next.dart';

/// The queue: what plays after the current episode, in order.
class UpNextScreen extends StatelessWidget {
  const UpNextScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const UpNextScreen());

  Future<void> _remove(BuildContext context, QueuedEpisode item) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await UpNext.instance.remove(item.episodeId);
    } catch (e) {
      debugPrint('Could not save the queue: $e');
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Could not save your queue')),
        );
    }
  }

  Future<void> _play(BuildContext context, QueuedEpisode item) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await PlayerService.instance.playQueued(item);
    } catch (e) {
      debugPrint('Playback failed: $e');
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Could not play that episode')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Up next')),
      body: ListenableBuilder(
        listenable: Listenable.merge([UpNext.instance, PlayerService.instance]),
        builder: (context, _) {
          final items = UpNext.instance.items;
          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Nothing up next. Long-press an episode to add it.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.separated(
            itemCount: items.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final item = items[index];
              final progress = PlayerService.instance
                  .positionFor(item.episodeId)
                  ?.progressLabel;
              return Dismissible(
                key: ValueKey(item.episodeId),
                background: Container(
                  color: Theme.of(context).colorScheme.errorContainer,
                ),
                onDismissed: (_) => _remove(context, item),
                child: ListTile(
                  leading: ShowArtwork(url: item.artworkUrl, size: 48),
                  title: Text(item.episodeTitle),
                  subtitle: Text(
                    progress == null
                        ? item.showTitle
                        : '${item.showTitle} · $progress',
                  ),
                  onTap: () => _play(context, item),
                ),
              );
            },
          );
        },
      ),
      bottomNavigationBar: const MiniPlayer(),
    );
  }
}
