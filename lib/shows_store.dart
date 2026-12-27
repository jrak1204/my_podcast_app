import 'package:flutter/foundation.dart';
import 'package:podcast_search/podcast_search.dart' show Podcast;
import 'package:sqflite/sqflite.dart';

import 'app_database.dart';
import 'episode_filter.dart';

/// Which end of a show's episodes comes first, by release date: used by
/// auto-download and by the episode list.
enum ReleaseOrder {
  oldestFirst('oldest', 'Oldest first'),
  newestFirst('newest', 'Newest first');

  const ReleaseOrder(this.saved, this.label);

  /// How it is written in the database.
  final String saved;
  final String label;

  /// The saved order, or oldest first if it isn't one we know.
  static ReleaseOrder parse(Object? value) => values.firstWhere(
    (order) => order.saved == value,
    orElse: () => oldestFirst,
  );
}

/// A podcast you are subscribed to.
class Show {
  const Show({
    required this.feedUrl,
    required this.title,
    this.artworkUrl,
    this.autoDownload = defaultAutoDownload,
    this.autoDownloadOrder = ReleaseOrder.oldestFirst,
    this.listSort = ReleaseOrder.oldestFirst,
    this.listFilters = const {},
    this.listSeason,
    this.skipAds = false,
  });

  /// The numbers of episodes you can choose to keep downloaded; 0 is Off.
  static const autoDownloadChoices = [0, 1, 3, 5, 10];
  static const defaultAutoDownload = 5;

  /// Identifies the show; downloads use the same address.
  final String feedUrl;
  final String title;
  final String? artworkUrl;

  /// How many unplayed episodes to keep downloaded; 0 means Off.
  final int autoDownload;
  final ReleaseOrder autoDownloadOrder;

  /// How the show's episode list is sorted.
  final ReleaseOrder listSort;

  /// The filter chips that are on, and the season picked (null: all).
  final Set<EpisodeFilter> listFilters;
  final int? listSeason;

  /// Whether ads in this show's downloads are found and skipped.
  final bool skipAds;

  /// Such as "5 episodes, oldest first", or "Off".
  String get autoDownloadLabel =>
      autoDownloadSummary(autoDownload, autoDownloadOrder);

  factory Show.fromPodcast(Podcast podcast, String feedUrl) => Show(
    feedUrl: feedUrl,
    title: podcast.title ?? feedUrl,
    artworkUrl: podcast.image,
  );

  factory Show.fromRow(Map<String, Object?> row) => Show(
    feedUrl: row['feed_url'] as String,
    title: row['title'] as String,
    artworkUrl: row['artwork_url'] as String?,
    autoDownload: parseAutoDownload(row['auto_download']),
    autoDownloadOrder: ReleaseOrder.parse(row['auto_download_order']),
    listSort: ReleaseOrder.parse(row['list_sort']),
    listFilters: EpisodeFilter.parseAll(row['list_filters']),
    listSeason: row['list_season'] as int?,
    skipAds: row['skip_ads'] == 1,
  );

  /// A saved number of episodes, or the default if it isn't one you can pick.
  static int parseAutoDownload(Object? value) =>
      value is int && autoDownloadChoices.contains(value)
      ? value
      : defaultAutoDownload;
}

/// "Off", "1 episode" or "5 episodes".
String autoDownloadCount(int count) => switch (count) {
  0 => 'Off',
  1 => '1 episode',
  _ => '$count episodes',
};

/// Such as "5 episodes, oldest first", or "Off".
String autoDownloadSummary(int count, ReleaseOrder order) => count == 0
    ? 'Off'
    : '${autoDownloadCount(count)}, ${order.label.toLowerCase()}';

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

  /// Saves how many episodes of a show to keep downloaded, and in which order.
  /// Saves how a show's episode list is sorted. Does nothing for a show you
  /// haven't added.
  static Future<void> setListSort(String feedUrl, ReleaseOrder sort) async {
    final db = await AppDatabase.open();
    await db.update(
      _table,
      {'list_sort': sort.saved},
      where: 'feed_url = ?',
      whereArgs: [feedUrl],
    );
  }

  /// Saves a show's filter chips and season (null: all seasons). Does
  /// nothing for a show you haven't added.
  static Future<void> setListFilters(
    String feedUrl, {
    required Set<EpisodeFilter> filters,
    required int? season,
  }) async {
    final db = await AppDatabase.open();
    await db.update(
      _table,
      {'list_filters': EpisodeFilter.saveAll(filters), 'list_season': season},
      where: 'feed_url = ?',
      whereArgs: [feedUrl],
    );
  }

  static Future<void> setAutoDownload(
    String feedUrl, {
    required int count,
    required ReleaseOrder order,
  }) async {
    final db = await AppDatabase.open();
    await db.update(
      _table,
      {'auto_download': count, 'auto_download_order': order.saved},
      where: 'feed_url = ?',
      whereArgs: [feedUrl],
    );
    _changes.value++;
  }

  static Future<void> setSkipAds(String feedUrl, bool on) async {
    final db = await AppDatabase.open();
    await db.update(
      _table,
      {'skip_ads': on ? 1 : 0},
      where: 'feed_url = ?',
      whereArgs: [feedUrl],
    );
    _changes.value++;
  }

  static Future<void> delete(String feedUrl) async {
    final db = await AppDatabase.open();
    await db.delete(_table, where: 'feed_url = ?', whereArgs: [feedUrl]);
    _changes.value++;
  }
}
