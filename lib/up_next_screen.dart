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

  Future<void> _save(
    BuildContext context,
    Future<void> Function() change,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await change();
    } catch (e) {
      debugPrint('Could not save the queue: $e');
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Could not save your queue')),
        );
    }
  }

  Future<void> _confirmClear(BuildContext context) async {
    final clear = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear your queue?'),
        content: const Text('All the episodes in Up next will be taken out.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (clear == true && context.mounted) {
      await _save(context, UpNext.instance.clear);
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
      appBar: AppBar(
        title: const Text('Up next'),
        actions: [
          ListenableBuilder(
            listenable: UpNext.instance,
            builder: (context, _) => UpNext.instance.items.isEmpty
                ? const SizedBox.shrink()
                : TextButton(
                    onPressed: () => _confirmClear(context),
                    child: const Text('Clear'),
                  ),
          ),
        ],
      ),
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
          // Drag by the handle only, so dragging and swiping an episode
          // away don't get in each other's way.
          return ReorderableListView.builder(
            buildDefaultDragHandles: false,
            itemCount: items.length,
            onReorderItem: (from, to) =>
                _save(context, () => UpNext.instance.move(from, to)),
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
                  trailing: ReorderableDragStartListener(
                    index: index,
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(Icons.drag_handle),
                    ),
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
