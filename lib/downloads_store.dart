import 'package:sqflite/sqflite.dart';

import 'ad_checks_store.dart';
import 'app_database.dart';

/// Where a download is in its life. Stored as its name ('downloading', ...).
enum DownloadStatus { downloading, downloaded, failed }

/// One row of the downloads database: one downloaded (or downloading) episode.
class DownloadRecord {
  const DownloadRecord({
    required this.episodeId,
    required this.feedUrl,
    required this.showTitle,
    required this.episodeTitle,
    required this.audioUrl,
    required this.fileName,
    required this.status,
    this.downloadedAt,
    this.publishedAt,
    this.length,
    this.description,
  });

  final String episodeId;
  final String feedUrl;
  final String showTitle;
  final String episodeTitle;
  final String audioUrl;

  /// File name inside the app's documents folder (not a full path, because
  /// the folder's full path can change between app installs).
  final String fileName;
  final DownloadStatus status;

  /// When the download finished. Null until status is downloaded.
  final DateTime? downloadedAt;

  /// When the episode was released, if the feed says so.
  final DateTime? publishedAt;

  /// How long the episode is, if the feed says so.
  final Duration? length;

  /// What the feed says about the episode, usually HTML.
  final String? description;

  /// The identity of an episode: feed guid plus feed address, or the audio
  /// address when the feed gives the episode no guid.
  static String idFor({
    required String feedUrl,
    required String guid,
    required String audioUrl,
  }) {
    return guid.trim().isNotEmpty ? '$feedUrl|${guid.trim()}' : audioUrl;
  }

  DownloadRecord copyWith({DownloadStatus? status, DateTime? downloadedAt}) {
    return DownloadRecord(
      episodeId: episodeId,
      feedUrl: feedUrl,
      showTitle: showTitle,
      episodeTitle: episodeTitle,
      audioUrl: audioUrl,
      fileName: fileName,
      status: status ?? this.status,
      downloadedAt: downloadedAt ?? this.downloadedAt,
      publishedAt: publishedAt,
      length: length,
      description: description,
    );
  }

  Map<String, Object?> toRow() => {
        'episode_id': episodeId,
        'feed_url': feedUrl,
        'show_title': showTitle,
        'episode_title': episodeTitle,
        'audio_url': audioUrl,
        'file_name': fileName,
        'status': status.name,
        'downloaded_at': downloadedAt?.millisecondsSinceEpoch,
        'published_at': publishedAt?.millisecondsSinceEpoch,
        'length_ms': length?.inMilliseconds,
        'description': description,
      };

  factory DownloadRecord.fromRow(Map<String, Object?> row) {
    final at = row['downloaded_at'] as int?;
    final published = row['published_at'] as int?;
    final lengthMs = row['length_ms'] as int?;
    return DownloadRecord(
      episodeId: row['episode_id'] as String,
      feedUrl: row['feed_url'] as String,
      showTitle: row['show_title'] as String,
      episodeTitle: row['episode_title'] as String,
      audioUrl: row['audio_url'] as String,
      fileName: row['file_name'] as String,
      status: DownloadStatus.values.byName(row['status'] as String),
      downloadedAt: at == null ? null : DateTime.fromMillisecondsSinceEpoch(at),
      publishedAt: published == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(published),
      length: lengthMs == null ? null : Duration(milliseconds: lengthMs),
      description: row['description'] as String?,
    );
  }
}

/// The downloads database (SQLite, in the app's databases folder).
/// Think of it like a tiny Laravel model with one table, `downloads`.
class DownloadsStore {
  static const _table = 'downloads';

  static Future<Database> _open() => AppDatabase.open();

  /// Insert a record, or replace the existing one with the same episode ID.
  /// The ads found in the old file go: the new one can have others.
  static Future<void> save(DownloadRecord record) async {
    final db = await _open();
    await db.insert(_table, record.toRow(),
        conflictAlgorithm: ConflictAlgorithm.replace);
    await AdChecksStore.delete(db, record.episodeId);
  }

  static Future<DownloadRecord?> find(String episodeId) async {
    final db = await _open();
    final rows = await db.query(_table,
        where: 'episode_id = ?', whereArgs: [episodeId], limit: 1);
    return rows.isEmpty ? null : DownloadRecord.fromRow(rows.first);
  }

  /// All records for one show, newest episode first, like most feeds.
  /// Episodes without a release date come last, newest download first.
  static Future<List<DownloadRecord>> forFeed(String feedUrl) async {
    final db = await _open();
    final rows = await db.query(_table,
        where: 'feed_url = ?',
        whereArgs: [feedUrl],
        orderBy: 'published_at DESC, downloaded_at DESC');
    return rows.map(DownloadRecord.fromRow).toList();
  }

  static Future<List<DownloadRecord>> all() async {
    final db = await _open();
    final rows = await db.query(_table, orderBy: 'downloaded_at DESC');
    return rows.map(DownloadRecord.fromRow).toList();
  }

  static Future<void> setStatus(String episodeId, DownloadStatus status) async {
    final db = await _open();
    await db.update(
      _table,
      {
        'status': status.name,
        'downloaded_at': status == DownloadStatus.downloaded
            ? DateTime.now().millisecondsSinceEpoch
            : null,
      },
      where: 'episode_id = ?',
      whereArgs: [episodeId],
    );
  }

  /// Saves what the feed says about an episode. What's null stays as it is.
  static Future<void> setDetails(
    String episodeId, {
    DateTime? publishedAt,
    Duration? length,
    String? description,
  }) async {
    final values = {
      'published_at': ?publishedAt?.millisecondsSinceEpoch,
      'length_ms': ?length?.inMilliseconds,
      'description': ?description,
    };
    if (values.isEmpty) return;
    final db = await _open();
    await db.update(
      _table,
      values,
      where: 'episode_id = ?',
      whereArgs: [episodeId],
    );
  }

  static Future<void> delete(String episodeId) async {
    final db = await _open();
    await db.delete(_table, where: 'episode_id = ?', whereArgs: [episodeId]);
    await AdChecksStore.delete(db, episodeId);
  }
}
