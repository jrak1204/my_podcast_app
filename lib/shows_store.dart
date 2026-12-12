import 'package:flutter/foundation.dart';

import 'app_database.dart';

/// A podcast you are subscribed to.
class Show {
  const Show({required this.feedUrl, required this.title, this.artworkUrl});

  /// Identifies the show; downloads use the same address.
  final String feedUrl;
  final String title;
  final String? artworkUrl;

  factory Show.fromRow(Map<String, Object?> row) => Show(
    feedUrl: row['feed_url'] as String,
    title: row['title'] as String,
    artworkUrl: row['artwork_url'] as String?,
  );
}

/// The `shows` table: one row per show you are subscribed to.
class ShowsStore {
  static const _table = 'shows';

  static final _changes = ValueNotifier<int>(0);

  /// Notifies when a show is added, updated or removed, so a screen listing
  /// shows can reload.
  static Listenable get changes => _changes;

  /// All shows, A to Z, ignoring upper/lower case.
  static Future<List<Show>> all() async {
    final db = await AppDatabase.open();
    final rows = await db.query(_table, orderBy: 'title COLLATE NOCASE');
    return rows.map(Show.fromRow).toList();
  }

  static Future<Show?> find(String feedUrl) async {
    final db = await AppDatabase.open();
    final rows = await db.query(
      _table,
      where: 'feed_url = ?',
      whereArgs: [feedUrl],
      limit: 1,
    );
    return rows.isEmpty ? null : Show.fromRow(rows.first);
  }

  /// Adds a show. If you already have it, its title and artwork are updated
  /// and the date you added it is kept.
  static Future<void> save(Show show) async {
    final db = await AppDatabase.open();
    final details = {'title': show.title, 'artwork_url': show.artworkUrl};
    await db.transaction((txn) async {
      final updated = await txn.update(
        _table,
        details,
        where: 'feed_url = ?',
        whereArgs: [show.feedUrl],
      );
      if (updated == 0) {
        await txn.insert(_table, {
          'feed_url': show.feedUrl,
          ...details,
          'added_at': DateTime.now().millisecondsSinceEpoch,
        });
      }
    });
    _changes.value++;
  }

  static Future<void> delete(String feedUrl) async {
    final db = await AppDatabase.open();
    await db.delete(_table, where: 'feed_url = ?', whereArgs: [feedUrl]);
    _changes.value++;
  }
}
