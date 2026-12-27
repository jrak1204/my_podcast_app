import 'package:sqflite/sqflite.dart';

/// The app's one SQLite database (file name kept from 0.1: downloads.db).
///
/// Each version adds tables in a numbered step, like Laravel migrations:
/// a new install runs every step, an existing install only the new ones,
/// so data from earlier versions is kept.
///   1 (0.1): downloads
///   2 (0.2): positions
///   3 (0.3): shows
///   4 (0.4): settings
///   5 (0.4): release date on downloads
///   6 (0.5): queue
///   7 (0.6): auto-download setting on shows
///   8 (0.7): each show's list sort and filters
///   9 (0.8): ignored episodes
///   10 (0.10): length and description on downloads
///   11 (1.0): ad skipping per show, and the ads found in each download
class AppDatabase {
  AppDatabase._();

  static const version = 11;
  static Database? _db;

  static Future<Database> open() async {
    final existing = _db;
    if (existing != null) return existing;
    final db = await openDatabase(
      '${await getDatabasesPath()}/downloads.db',
      version: version,
      onCreate: (db, version) async {
        await _migrate(db, from: 0, to: version);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        await _migrate(db, from: oldVersion, to: newVersion);
      },
    );
    _db = db;
    return db;
  }

  static Future<void> _migrate(
    Database db, {
    required int from,
    required int to,
  }) async {
    if (from < 1 && to >= 1) {
      await db.execute('''
        CREATE TABLE downloads (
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
      await db.execute(
        'CREATE INDEX idx_downloads_feed ON downloads (feed_url)',
      );
    }
    if (from < 2 && to >= 2) {
      await db.execute('''
        CREATE TABLE positions (
          episode_id  TEXT PRIMARY KEY,
          position_ms INTEGER NOT NULL,
          length_ms   INTEGER,
          finished    INTEGER NOT NULL DEFAULT 0,
          updated_at  INTEGER NOT NULL
        )
      ''');
    }
    if (from < 3 && to >= 3) {
      await db.execute('''
        CREATE TABLE shows (
          feed_url    TEXT PRIMARY KEY,
          title       TEXT NOT NULL,
          artwork_url TEXT,
          added_at    INTEGER NOT NULL
        )
      ''');
    }
    if (from < 4 && to >= 4) {
      await db.execute('''
        CREATE TABLE settings (
          name  TEXT PRIMARY KEY,
          value TEXT NOT NULL
        )
      ''');
    }
    if (from < 5 && to >= 5) {
      await db.execute('ALTER TABLE downloads ADD COLUMN published_at INTEGER');
    }
    if (from < 6 && to >= 6) {
      await db.execute('''
        CREATE TABLE queue (
          episode_id    TEXT PRIMARY KEY,
          feed_url      TEXT NOT NULL,
          show_title    TEXT NOT NULL,
          artwork_url   TEXT,
          episode_title TEXT NOT NULL,
          guid          TEXT NOT NULL,
          audio_url     TEXT NOT NULL,
          published_at  INTEGER,
          place         INTEGER NOT NULL
        )
      ''');
    }
    if (from < 7 && to >= 7) {
      // Every show, old or new, starts at 5 episodes, oldest first.
      await db.execute(
        'ALTER TABLE shows ADD COLUMN auto_download INTEGER NOT NULL DEFAULT 5',
      );
      await db.execute(
        "ALTER TABLE shows ADD COLUMN auto_download_order TEXT NOT NULL "
        "DEFAULT 'oldest'",
      );
    }
    if (from < 8 && to >= 8) {
      // How each show's episode list is sorted and filtered (0.7).
      // Every show starts at oldest first, with no filters.
      await db.execute(
        "ALTER TABLE shows ADD COLUMN list_sort TEXT NOT NULL DEFAULT 'oldest'",
      );
      await db.execute(
        "ALTER TABLE shows ADD COLUMN list_filters TEXT NOT NULL DEFAULT ''",
      );
      await db.execute('ALTER TABLE shows ADD COLUMN list_season INTEGER');
    }
    if (from < 9 && to >= 9) {
      // Episodes you've ignored, which auto-download skips (0.8).
      await db.execute('''
        CREATE TABLE ignored_episodes (
          episode_id TEXT PRIMARY KEY,
          feed_url   TEXT NOT NULL
        )
      ''');
    }
    if (from < 10 && to >= 10) {
      // For the details page and the episode list, offline.
      await db.execute('ALTER TABLE downloads ADD COLUMN length_ms INTEGER');
      await db.execute('ALTER TABLE downloads ADD COLUMN description TEXT');
    }
    if (from < 11 && to >= 11) {
      // Off for every show until you switch it on.
      await db.execute(
        'ALTER TABLE shows ADD COLUMN skip_ads INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute('''
        CREATE TABLE ad_checks (
          episode_id TEXT PRIMARY KEY,
          state      TEXT NOT NULL,
          ads        TEXT,
          failures   INTEGER NOT NULL DEFAULT 0,
          work       TEXT
        )
      ''');
    }
  }
}
