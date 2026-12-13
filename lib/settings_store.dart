import 'package:sqflite/sqflite.dart';

import 'app_database.dart';

/// The `settings` table: one row per setting, a name and a value.
/// What the values mean is up to the code that uses them.
class SettingsStore {
  static const _table = 'settings';

  static Future<Map<String, String>> all() async {
    final db = await AppDatabase.open();
    return {
      for (final row in await db.query(_table))
        row['name'] as String: row['value'] as String,
    };
  }

  static Future<void> save(String name, String value) async {
    final db = await AppDatabase.open();
    await db.insert(_table, {
      'name': name,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<void> delete(String name) async {
    final db = await AppDatabase.open();
    await db.delete(_table, where: 'name = ?', whereArgs: [name]);
  }
}
