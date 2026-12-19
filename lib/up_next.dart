import 'package:flutter/foundation.dart';
import 'package:podcast_search/podcast_search.dart';
import 'package:sqflite/sqflite.dart';

import 'app_database.dart';
import 'download_manager.dart';

/// One episode in the queue, with everything needed to play it without
/// loading its feed (it can come from any show).
class QueuedEpisode {
  const QueuedEpisode({
    required this.episodeId,
    required this.feedUrl,
    required this.showTitle,
    required this.episodeTitle,
    required this.guid,
    required this.audioUrl,
    this.artworkUrl,
    this.publishedAt,
  });

  /// Null if the episode has no audio, which can't be queued.
  static QueuedEpisode? from({
    required String feedUrl,
    required Podcast podcast,
    required Episode episode,
  }) {
    final audioUrl = episode.contentUrl ?? '';
    if (audioUrl.isEmpty) return null;
    return QueuedEpisode(
      episodeId: DownloadManager.episodeIdFor(feedUrl, episode),
      feedUrl: feedUrl,
      showTitle: podcast.title ?? feedUrl,
      artworkUrl: podcast.image,
      episodeTitle: episode.title,
      guid: episode.guid,
      audioUrl: audioUrl,
      publishedAt: episode.publicationDate,
    );
  }

  /// Same ID as downloads and positions.
  final String episodeId;
  final String feedUrl;
  final String showTitle;
  final String? artworkUrl;
  final String episodeTitle;
  final String guid;
  final String audioUrl;
  final DateTime? publishedAt;

  /// The show and episode the player needs.
  Podcast get podcast =>
      Podcast(url: feedUrl, title: showTitle, image: artworkUrl);

  Episode get episode => Episode(
    guid: guid,
    title: episodeTitle,
    description: '',
    length: 0,
    contentUrl: audioUrl,
    publicationDate: publishedAt,
  );

  Map<String, Object?> toRow(int place) => {
    'episode_id': episodeId,
    'feed_url': feedUrl,
    'show_title': showTitle,
    'artwork_url': artworkUrl,
    'episode_title': episodeTitle,
    'guid': guid,
    'audio_url': audioUrl,
    'published_at': publishedAt?.millisecondsSinceEpoch,
    'place': place,
  };

  factory QueuedEpisode.fromRow(Map<String, Object?> row) {
    final published = row['published_at'] as int?;
    return QueuedEpisode(
      episodeId: row['episode_id'] as String,
      feedUrl: row['feed_url'] as String,
      showTitle: row['show_title'] as String,
      artworkUrl: row['artwork_url'] as String?,
      episodeTitle: row['episode_title'] as String,
      guid: row['guid'] as String,
      audioUrl: row['audio_url'] as String,
      publishedAt: published == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(published),
    );
  }
}

/// The `queue` table. The queue is short, so every change saves it whole.
class QueueStore {
  static const _table = 'queue';

  static Future<List<QueuedEpisode>> all() async {
    final db = await AppDatabase.open();
    final rows = await db.query(_table, orderBy: 'place');
    return rows.map(QueuedEpisode.fromRow).toList();
  }

  static Future<void> saveAll(List<QueuedEpisode> queue) async {
    final db = await AppDatabase.open();
    await db.transaction((txn) async {
      await txn.delete(_table);
      for (var i = 0; i < queue.length; i++) {
        await txn.insert(
          _table,
          queue[i].toRow(i),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }
}

/// Where to put an episode in the queue.
enum QueuePlace { next, last }

/// [queue] with [item] added at [place]. If it was already queued, it moves
/// there instead of appearing twice.
List<QueuedEpisode> placedIn(
  List<QueuedEpisode> queue,
  QueuedEpisode item,
  QueuePlace place,
) {
  final rest = [
    for (final q in queue)
      if (q.episodeId != item.episodeId) q,
  ];
  return place == QueuePlace.next ? [item, ...rest] : [...rest, item];
}

/// [queue] with the episode at [from] moved so that it ends up at [to].
List<QueuedEpisode> movedIn(List<QueuedEpisode> queue, int from, int to) {
  final items = [...queue];
  final item = items.removeAt(from);
  items.insert(to, item);
  return items;
}

/// The up next queue: the episodes you lined up, in order. Read once in
/// main(); every change is shown at once, then saved.
class UpNext extends ChangeNotifier {
  UpNext._();

  static final UpNext instance = UpNext._();

  List<QueuedEpisode> _items = const [];

  List<QueuedEpisode> get items => _items;

  Future<void> load() async {
    _items = List.unmodifiable(await QueueStore.all());
    notifyListeners();
  }

  /// Throws if the change could not be saved; it then lasts until the app
  /// is closed.
  Future<void> add(QueuedEpisode item, QueuePlace place) =>
      _change(placedIn(_items, item, place));

  Future<void> remove(String episodeId) => _change([
    for (final q in _items)
      if (q.episodeId != episodeId) q,
  ]);

  /// Moves an episode to a new place; see [movedIn].
  Future<void> move(int from, int to) => _change(movedIn(_items, from, to));

  /// Empties the queue.
  Future<void> clear() => _change(const []);

  /// Takes out every episode of a show (when the show is removed).
  Future<void> removeShow(String feedUrl) {
    if (!_items.any((q) => q.feedUrl == feedUrl)) return Future.value();
    return _change([
      for (final q in _items)
        if (q.feedUrl != feedUrl) q,
    ]);
  }

  Future<void> _change(List<QueuedEpisode> items) {
    _items = List.unmodifiable(items);
    notifyListeners();
    return QueueStore.saveAll(_items);
  }
}
