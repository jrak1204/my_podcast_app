import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import 'app_database.dart';
import 'download_manager.dart';
import 'downloads_store.dart';
import 'player_service.dart';

/// Episodes you've ignored: auto-download skips them. You can still download
/// one by hand. One shared instance (`IgnoredEpisodes.instance`); screens
/// listen to it and rebuild when it changes.
class IgnoredEpisodes extends ChangeNotifier {
  IgnoredEpisodes._();
  static final instance = IgnoredEpisodes._();

  static const _table = 'ignored_episodes';

  final Set<String> _ids = {};

  bool isIgnored(String episodeId) => _ids.contains(episodeId);

  /// Reads the saved list. Call once in main(), before the first screen.
  Future<void> load() async {
    final db = await AppDatabase.open();
    final rows = await db.query(_table, columns: ['episode_id']);
    _ids
      ..clear()
      ..addAll(rows.map((r) => r['episode_id'] as String));
    notifyListeners();
  }

  /// Ignores an episode and deletes its download, if it has one (stopping the
  /// player first if it's playing). Played state and position are kept.
  Future<void> ignore({
    required String feedUrl,
    required String episodeId,
  }) async {
    final db = await AppDatabase.open();
    await db.insert(_table, {
      'episode_id': episodeId,
      'feed_url': feedUrl,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    _ids.add(episodeId);
    notifyListeners();
    final downloads = DownloadManager.instance;
    final record = downloads.recordFor(episodeId);
    if (record == null) return;
    await PlayerService.instance.stopIfCurrent(episodeId);
    await downloads.delete(episodeId);
    if (record.status == DownloadStatus.downloading) {
      await downloads.cancel(episodeId);
    }
  }

  Future<void> stopIgnoring(String episodeId) async {
    final db = await AppDatabase.open();
    await db.delete(_table, where: 'episode_id = ?', whereArgs: [episodeId]);
    _ids.remove(episodeId);
    notifyListeners();
  }

  /// Forgets every ignored episode of a show (when the show is removed).
  Future<void> removeShow(String feedUrl) async {
    final db = await AppDatabase.open();
    final rows = await db.query(
      _table,
      columns: ['episode_id'],
      where: 'feed_url = ?',
      whereArgs: [feedUrl],
    );
    await db.delete(_table, where: 'feed_url = ?', whereArgs: [feedUrl]);
    _ids.removeAll(rows.map((r) => r['episode_id'] as String));
    notifyListeners();
  }
}
