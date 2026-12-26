import 'package:flutter/material.dart';

import 'download_manager.dart';
import 'downloads_store.dart';
import 'ignored_episodes.dart';
import 'player_service.dart';

/// The menu line that ignores an episode, or stops ignoring it.
Widget ignoreMenuTile(String episodeId, {required VoidCallback onTap}) {
  final ignored = IgnoredEpisodes.instance.isIgnored(episodeId);
  return ListTile(
    leading: Icon(ignored ? Icons.visibility_outlined : Icons.block),
    title: Text(ignored ? 'Stop ignoring' : 'Ignore'),
    subtitle: ignored ? null : const Text("Auto-download skips it"),
    onTap: onTap,
  );
}

/// Ignores the episode (deleting its download), or stops ignoring it. Asks
/// first only when that deletes the download of an episode you haven't played.
Future<void> toggleIgnore(
  BuildContext context, {
  required String feedUrl,
  required String episodeId,
  required String title,
}) async {
  final store = IgnoredEpisodes.instance;
  final messenger = ScaffoldMessenger.of(context);
  void show(String message) => messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
  try {
    if (store.isIgnored(episodeId)) {
      await store.stopIgnoring(episodeId);
      show('No longer ignoring $title');
      return;
    }
    final status = DownloadManager.instance.recordFor(episodeId)?.status;
    final hasDownload =
        status == DownloadStatus.downloaded ||
        status == DownloadStatus.downloading;
    final played =
        PlayerService.instance.positionFor(episodeId)?.finished ?? false;
    if (hasDownload && !played) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          content: Text('Ignore $title? Its download will be deleted.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Ignore'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    await store.ignore(feedUrl: feedUrl, episodeId: episodeId);
    show('Ignoring $title');
  } catch (e) {
    debugPrint('Could not change ignoring: $e');
    show('Could not save that');
  }
}
