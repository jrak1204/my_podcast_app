import 'package:sqflite/sqflite.dart';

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
      };

  factory DownloadRecord.fromRow(Map<String, Object?> row) {
    final at = row['downloaded_at'] as int?;
    return DownloadRecord(
      episodeId: row['episode_id'] as String,
      feedUrl: row['feed_url'] as String,
      showTitle: row['show_title'] as String,
      episodeTitle: row['episode_title'] as String,
      audioUrl: row['audio_url'] as String,
      fileName: row['file_name'] as String,
      status: DownloadStatus.values.byName(row['status'] as String),
      downloadedAt: at == null ? null : DateTime.fromMillisecondsSinceEpoch(at),
    );
  }
}

/// The downloads database (SQLite, in the app's databases folder).
/// Think of it like a tiny Laravel model with one table, `downloads`.
class DownloadsStore {
  static const _table = 'downloads';
  static Database? _db;

  static Future<Database> _open() async {
    final existing = _db;
    if (existing != null) return existing;
    final db = await openDatabase(
      '${await getDatabasesPath()}/downloads.db',
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_table (
            episode_id    TEXT PRIMARY KEY,
            feed_url      TEXT NOT NULL,
            show_title    TEXT NOT NULL,
            episode_title TEXT NOT NULL,
            audio_url     TEXT NOT NULL,
            file_name     TEXT NOT NULL,
            status        TEXT NOT NULL,
            downloaded_at INTEGER
          )
        ''');
        await db.execute('CREATE INDEX idx_downloads_feed ON $_table (feed_url)');
      },
    );
    _db = db;
    return db;
  }

  /// Insert a record, or replace the existing one with the same episode ID.
  static Future<void> save(DownloadRecord record) async {
    final db = await _open();
    await db.insert(_table, record.toRow(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<DownloadRecord?> find(String episodeId) async {
    final db = await _open();
    final rows = await db.query(_table,
        where: 'episode_id = ?', whereArgs: [episodeId], limit: 1);
    return rows.isEmpty ? null : DownloadRecord.fromRow(rows.first);
  }

  /// All records for one show, newest download first.
  static Future<List<DownloadRecord>> forFeed(String feedUrl) async {
    final db = await _open();
    final rows = await db.query(_table,
        where: 'feed_url = ?',
        whereArgs: [feedUrl],
        orderBy: 'downloaded_at DESC');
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

  static Future<void> delete(String episodeId) async {
    final db = await _open();
    await db.delete(_table, where: 'episode_id = ?', whereArgs: [episodeId]);
  }
}
