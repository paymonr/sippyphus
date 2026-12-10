import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../domain/local_date.dart';
import '../domain/models.dart';
import 'water_repository.dart';

class SqliteWaterRepository implements WaterRepository {
  SqliteWaterRepository._(this._db);

  final Database _db;

  static const _settingsKey = 'settings';

  static Future<SqliteWaterRepository> open(
      {String? path, DatabaseFactory? factory}) async {
    final f = factory ?? databaseFactory;
    final dbPath = path ?? p.join(await f.getDatabasesPath(), 'sippyphus.db');
    final db = await f.openDatabase(dbPath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) async {
            await db.execute('''
              CREATE TABLE entries(
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                logged_at_utc INTEGER NOT NULL,
                local_date TEXT NOT NULL,
                utc_offset_min INTEGER NOT NULL,
                amount_ml INTEGER NOT NULL CHECK(amount_ml > 0))''');
            await db.execute('CREATE INDEX entries_local_date ON entries(local_date)');
            await db.execute('''
              CREATE TABLE goal_changes(
                effective_date TEXT PRIMARY KEY,
                goal_ml INTEGER NOT NULL CHECK(goal_ml > 0))''');
            await db.execute(
                'CREATE TABLE settings(key TEXT PRIMARY KEY, value TEXT NOT NULL)');
            await db.execute(
                'CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT NOT NULL)');
          },
        ));
    return SqliteWaterRepository._(db);
  }

  Future<void> close() => _db.close();

  static Map<String, Object?> _entryRow(Entry e) => {
        'logged_at_utc': e.loggedAtUtc.millisecondsSinceEpoch,
        'local_date': e.localDate.toIso(),
        'utc_offset_min': e.utcOffsetMinutes,
        'amount_ml': e.amountMl,
      };

  static Entry _entry(Map<String, Object?> r) => Entry(
        id: r['id'] as int,
        loggedAtUtc: DateTime.fromMillisecondsSinceEpoch(
            r['logged_at_utc'] as int,
            isUtc: true),
        localDate: LocalDate.parse(r['local_date'] as String),
        utcOffsetMinutes: r['utc_offset_min'] as int,
        amountMl: r['amount_ml'] as int,
      );

  @override
  Future<List<Entry>> allEntries() async =>
      (await _db.query('entries', orderBy: 'logged_at_utc, id'))
          .map(_entry)
          .toList();

  @override
  Future<Entry> addEntry(Entry e) async {
    final id = await _db.insert('entries', _entryRow(e));
    return Entry(
        id: id,
        loggedAtUtc: e.loggedAtUtc,
        localDate: e.localDate,
        utcOffsetMinutes: e.utcOffsetMinutes,
        amountMl: e.amountMl);
  }

  @override
  Future<void> updateEntry(Entry e) async {
    if (e.id == null) throw ArgumentError('Entry has no id');
    await _db.update('entries', _entryRow(e), where: 'id = ?', whereArgs: [e.id]);
  }

  @override
  Future<void> deleteEntry(int id) =>
      _db.delete('entries', where: 'id = ?', whereArgs: [id]);

  @override
  Future<List<GoalChange>> goalChanges() async =>
      (await _db.query('goal_changes', orderBy: 'effective_date'))
          .map((r) => GoalChange(LocalDate.parse(r['effective_date'] as String),
              r['goal_ml'] as int))
          .toList();

  @override
  Future<void> setGoal(LocalDate effective, int goalMl) => _db.insert(
      'goal_changes', {'effective_date': effective.toIso(), 'goal_ml': goalMl},
      conflictAlgorithm: ConflictAlgorithm.replace);

  @override
  Future<AppSettings> loadSettings() async {
    final rows = await _db.query('settings',
        where: 'key = ?', whereArgs: [_settingsKey]);
    if (rows.isEmpty) return AppSettings.defaults();
    return AppSettings.fromJson(jsonDecode(rows.single['value'] as String));
  }

  @override
  Future<void> saveSettings(AppSettings s) => _saveSettings(_db, s);

  static Future<void> _saveSettings(DatabaseExecutor db, AppSettings s) =>
      db.insert('settings', {'key': _settingsKey, 'value': jsonEncode(s.toJson())},
          conflictAlgorithm: ConflictAlgorithm.replace);

  @override
  Future<void> replaceAll(
      List<Entry> entries, List<GoalChange> goals, AppSettings s) {
    return _db.transaction((txn) async {
      await txn.delete('entries');
      await txn.delete('goal_changes');
      for (final e in entries) {
        await txn.insert('entries', _entryRow(e));
      }
      for (final g in goals) {
        await txn.insert('goal_changes',
            {'effective_date': g.effectiveDate.toIso(), 'goal_ml': g.goalMl});
      }
      await _saveSettings(txn, s);
    });
  }

  @override
  Future<String?> getMeta(String key) async {
    final rows = await _db.query('meta', where: 'key = ?', whereArgs: [key]);
    return rows.isEmpty ? null : rows.single['value'] as String;
  }

  @override
  Future<void> setMeta(String key, String value) => _db.insert(
      'meta', {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace);
}
