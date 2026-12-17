import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/record_model.dart';

/// SQLite 数据库封装：负责建表与记录表的增删改查。
class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  static const String dbName = 'rhythm_app.db';
  static const String tableRecords = 'records';

  Database? _database;

  Future<Database> get database async {
    _database ??= await _init();
    return _database!;
  }

  Future<Database> _init() async {
    final dir = await getDatabasesPath();
    final path = p.join(dir, dbName);
    return openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableRecords (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        timestamp INTEGER NOT NULL,
        count INTEGER NOT NULL DEFAULT 1,
        duration_minutes INTEGER NOT NULL DEFAULT 0,
        comfort_score INTEGER NOT NULL DEFAULT 0,
        note TEXT NOT NULL DEFAULT '',
        extra_fields_json TEXT NOT NULL DEFAULT '{}'
      )
    ''');
  }

  /// 新增记录，返回自增主键。
  Future<int> insertRecord(RecordModel record) async {
    final db = await database;
    return db.insert(tableRecords, record.toMap());
  }

  /// 按主键删除记录，返回受影响行数。
  Future<int> deleteRecord(int id) async {
    final db = await database;
    return db.delete(
      tableRecords,
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  /// 按主键更新记录，返回受影响行数。
  Future<int> updateRecord(RecordModel record) async {
    final db = await database;
    return db.update(
      tableRecords,
      record.toMap(),
      where: 'id = ?',
      whereArgs: <Object?>[record.id],
    );
  }

  /// 查询单条记录。
  Future<RecordModel?> getRecord(int id) async {
    final db = await database;
    final rows = await db.query(
      tableRecords,
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return RecordModel.fromMap(rows.first);
  }

  /// 查询全部记录，按时间倒序。
  Future<List<RecordModel>> getAllRecords() async {
    final db = await database;
    final rows = await db.query(tableRecords, orderBy: 'timestamp DESC');
    return rows.map(RecordModel.fromMap).toList();
  }

  /// 查询指定时间区间内的记录（含 `start`，不含 `end`），按时间倒序。
  Future<List<RecordModel>> getRecordsBetween(
    DateTime start,
    DateTime end,
  ) async {
    final db = await database;
    final rows = await db.query(
      tableRecords,
      where: 'timestamp >= ? AND timestamp < ?',
      whereArgs: <Object?>[
        start.millisecondsSinceEpoch,
        end.millisecondsSinceEpoch,
      ],
      orderBy: 'timestamp DESC',
    );
    return rows.map(RecordModel.fromMap).toList();
  }

  /// 清空记录表，返回受影响行数。
  Future<int> clearAllRecords() async {
    final db = await database;
    return db.delete(tableRecords);
  }

  /// 事务批量插入，返回插入条数。
  Future<int> insertAllRecords(List<RecordModel> records) async {
    final db = await database;
    var count = 0;
    await db.transaction((txn) async {
      for (final r in records) {
        await txn.insert(tableRecords, r.toMap());
        count++;
      }
    });
    return count;
  }

  /// 事务内清空并批量写入（覆盖恢复）。
  Future<void> replaceAllRecords(List<RecordModel> records) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(tableRecords);
      for (final r in records) {
        await txn.insert(tableRecords, r.toMap());
      }
    });
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
