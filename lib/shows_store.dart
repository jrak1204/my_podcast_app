import 'package:flutter/foundation.dart';
import 'package:podcast_search/podcast_search.dart' show Podcast;
import 'package:sqflite/sqflite.dart';

import 'app_database.dart';

/// A podcast you are subscribed to.
class Show {
  const Show({required this.feedUrl, required this.title, this.artworkUrl});

  /// Identifies the show; downloads use the same address.
  final String feedUrl;
  final String title;
  final String? artworkUrl;

  factory Show.fromPodcast(Podcast podcast, String feedUrl) => Show(
    feedUrl: feedUrl,
    title: podcast.title ?? feedUrl,
    artworkUrl: podcast.image,
  );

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
    await db.transaction((txn) async {
      if (await _update(txn, show)) return;
      await txn.insert(_table, {
        'feed_url': show.feedUrl,
        'title': show.title,
        'artwork_url': show.artworkUrl,
        'added_at': DateTime.now().millisecondsSinceEpoch,
      });
    });
    _changes.value++;
  }

  /// Updates the title and artwork of a show you have, for example after
  /// loading its feed. Does nothing for a show you haven't added.
  static Future<void> refresh(Show show) async {
    try {
      if (await _update(await AppDatabase.open(), show)) _changes.value++;
    } catch (e) {
      // Not worth stopping for: the old title and artwork still work.
      debugPrint('Could not update a show: $e');
    }
  }

  /// Returns whether the show was there to update. Known artwork is kept when
  /// [show] has none.
  static Future<bool> _update(DatabaseExecutor db, Show show) async {
    final updated = await db.update(
      _table,
      {'title': show.title, 'artwork_url': ?show.artworkUrl},
      where: 'feed_url = ?',
      whereArgs: [show.feedUrl],
    );
    return updated > 0;
  }

  static Future<void> delete(String feedUrl) async {
    final db = await AppDatabase.open();
    await db.delete(_table, where: 'feed_url = ?', whereArgs: [feedUrl]);
    _changes.value++;
  }
}
