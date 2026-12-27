import 'package:sqflite/sqflite.dart';

import 'ad_rules.dart';
import 'app_database.dart';

/// Where the check of a download is. Stored as its name.
enum AdCheckState {
  /// In line, or cut short: it's still to be done.
  waiting,
  done,
  failed,

  /// This file can't be checked.
  unsupported,
}

/// What is known about the ads in one download.
class AdCheck {
  const AdCheck({
    required this.episodeId,
    required this.state,
    this.ads = const [],
    this.failures = 0,
  });

  final String episodeId;
  final AdCheckState state;
  final List<AdBreak> ads;

  /// How often it failed in a row.
  final int failures;
}

/// The `ad_checks` table: one row per download that was, or will be, checked.
/// DownloadsStore removes the row together with the download, or when it's
/// downloaded again: a new file can hold other ads.
class AdChecksStore {
  static const table = 'ad_checks';

  static Future<List<AdCheck>> all() async {
    final db = await AppDatabase.open();
    // Not the work: it can be big, and is only needed while checking.
    final rows = await db.query(
      table,
      columns: ['episode_id', 'state', 'ads', 'failures'],
    );
    return [
      for (final row in rows)
        AdCheck(
          episodeId: row['episode_id'] as String,
          state: AdCheckState.values.byName(row['state'] as String),
          ads: AdBreak.decode(row['ads'] as String?),
          failures: row['failures'] as int,
        ),
    ];
  }

  /// Saves where a check is. The work so far is kept while it's waiting.
  /// Does nothing if the download is gone.
  static Future<bool> save(AdCheck check) async {
    final db = await AppDatabase.open();
    return db.transaction((txn) async {
      final there = await txn.query(
        'downloads',
        columns: ['episode_id'],
        where: 'episode_id = ?',
        whereArgs: [check.episodeId],
      );
      if (there.isEmpty) return false;
      final values = {
        'state': check.state.name,
        'ads': AdBreak.encode(check.ads),
        'failures': check.failures,
        if (check.state == AdCheckState.done ||
            check.state == AdCheckState.unsupported)
          'work': null,
      };
      final updated = await txn.update(
        table,
        values,
        where: 'episode_id = ?',
        whereArgs: [check.episodeId],
      );
      if (updated == 0) {
        await txn.insert(table, {'episode_id': check.episodeId, ...values});
      }
      return true;
    });
  }

  /// What was answered so far about a download, if anything.
  static Future<String?> work(String episodeId) async {
    final db = await AppDatabase.open();
    final rows = await db.query(
      table,
      columns: ['work'],
      where: 'episode_id = ?',
      whereArgs: [episodeId],
    );
    return rows.firstOrNull?['work'] as String?;
  }

  static Future<void> saveWork(String episodeId, String work) async {
    final db = await AppDatabase.open();
    await db.update(
      table,
      {'work': work},
      where: 'episode_id = ?',
      whereArgs: [episodeId],
    );
  }

  static Future<void> delete(DatabaseExecutor db, String episodeId) =>
      db.delete(table, where: 'episode_id = ?', whereArgs: [episodeId]);
}
