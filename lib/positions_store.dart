import 'package:sqflite/sqflite.dart';

import 'app_database.dart';

/// Where you stopped in one episode.
class PositionRecord {
  const PositionRecord({
    required this.episodeId,
    required this.position,
    required this.length,
    required this.finished,
    required this.updatedAt,
  });

  /// Same episode ID as downloads.
  final String episodeId;
  final Duration position;

  /// Episode length, when known (needed for "N min left").
  final Duration? length;
  final bool finished;
  final DateTime updatedAt;

  /// Stopping within this much of the end counts as finished.
  static const finishedWithin = Duration(seconds: 30);

  /// Whether the episode counts as finished after saving [position].
  ///
  /// Finished when within the last 30 seconds. A finished episode that is
  /// being played again stays finished until it passes 30 seconds in.
  static bool finishedAfter({
    required Duration position,
    required Duration? length,
    required bool wasFinished,
  }) {
    final nearEnd =
        length != null &&
        length > Duration.zero &&
        length - position <= finishedWithin;
    return nearEnd || (wasFinished && position < finishedWithin);
  }

  /// The small line under an episode row: "Played", "23 min left", or null
  /// for an episode not started yet.
  String? get progressLabel {
    if (finished) return 'Played';
    if (position <= Duration.zero) return null;
    final total = length;
    if (total == null || total <= Duration.zero) return 'Started';
    final leftSeconds = (total - position).inSeconds;
    final minutes = (leftSeconds / 60).ceil().clamp(1, 1 << 30);
    return '$minutes min left';
  }

  /// Where tapping the episode should start playing.
  Duration get resumeAt => finished ? Duration.zero : position;

  Map<String, Object?> toRow() => {
    'episode_id': episodeId,
    'position_ms': position.inMilliseconds,
    'length_ms': length?.inMilliseconds,
    'finished': finished ? 1 : 0,
    'updated_at': updatedAt.millisecondsSinceEpoch,
  };

  factory PositionRecord.fromRow(Map<String, Object?> row) {
    final lengthMs = row['length_ms'] as int?;
    return PositionRecord(
      episodeId: row['episode_id'] as String,
      position: Duration(milliseconds: row['position_ms'] as int),
      length: lengthMs == null ? null : Duration(milliseconds: lengthMs),
      finished: (row['finished'] as int) == 1,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(row['updated_at'] as int),
    );
  }
}

/// The `positions` table: one row per episode you have started.
class PositionsStore {
  static const _table = 'positions';

  static Future<PositionRecord?> find(String episodeId) async {
    final db = await AppDatabase.open();
    final rows = await db.query(
      _table,
      where: 'episode_id = ?',
      whereArgs: [episodeId],
      limit: 1,
    );
    return rows.isEmpty ? null : PositionRecord.fromRow(rows.first);
  }

  static Future<List<PositionRecord>> all() async {
    final db = await AppDatabase.open();
    final rows = await db.query(_table);
    return rows.map(PositionRecord.fromRow).toList();
  }

  /// Saves [position] for an episode, working out "finished" from the
  /// previous row. [completed] means it played to the very end.
  static Future<PositionRecord> save({
    required String episodeId,
    required Duration position,
    required Duration? length,
    bool completed = false,
  }) async {
    final previous = await find(episodeId);
    final record = PositionRecord(
      episodeId: episodeId,
      position: position,
      length: length ?? previous?.length,
      finished:
          completed ||
          PositionRecord.finishedAfter(
            position: position,
            length: length ?? previous?.length,
            wasFinished: previous?.finished ?? false,
          ),
      updatedAt: DateTime.now(),
    );
    final db = await AppDatabase.open();
    await db.insert(
      _table,
      record.toRow(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return record;
  }

  static Future<void> delete(String episodeId) async {
    final db = await AppDatabase.open();
    await db.delete(_table, where: 'episode_id = ?', whereArgs: [episodeId]);
  }
}
