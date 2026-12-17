import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/record_model.dart';
import '../services/database_helper.dart';
import '../services/leaderboard_service.dart';
import '../services/settings_service.dart';

/// 数据库单例。
final databaseProvider = Provider<DatabaseHelper>((ref) => DatabaseHelper.instance);

/// 设置服务单例。
final settingsServiceProvider =
    Provider<SettingsService>((ref) => SettingsService.instance);

/// 当前选中的日期（天粒度）。
final selectedDateProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

/// 全部记录（按时间倒序）。
final allRecordsProvider = FutureProvider<List<RecordModel>>((ref) async {
  final db = ref.watch(databaseProvider);
  return db.getAllRecords();
});

/// 当前选中日期的记录（按时间倒序）。
final selectedDateRecordsProvider = FutureProvider<List<RecordModel>>((ref) async {
  final db = ref.watch(databaseProvider);
  final day = ref.watch(selectedDateProvider);
  final start = DateTime(day.year, day.month, day.day);
  final end = start.add(const Duration(days: 1));
  return db.getRecordsBetween(start, end);
});

/// 当前选中日期的记录总次数。
final selectedDateCountProvider = FutureProvider<int>((ref) async {
  final records = await ref.watch(selectedDateRecordsProvider.future);
  var total = 0;
  for (final record in records) {
    total += record.count;
  }
  return total;
});

/// 新增或更新记录，并刷新相关数据。
Future<void> saveRecord(WidgetRef ref, RecordModel record) async {
  final db = ref.read(databaseProvider);
  if (record.id != null) {
    await db.updateRecord(record);
  } else {
    await db.insertRecord(record);
  }
  ref.invalidate(allRecordsProvider);
  ref.invalidate(selectedDateRecordsProvider);
  LeaderboardService.syncFromLocal();
}

/// 生成 30 天演示数据，并刷新相关数据。
Future<void> generateMockData(WidgetRef ref) async {
  await ref.read(settingsServiceProvider).generateMockRecords();
  ref.invalidate(allRecordsProvider);
  ref.invalidate(selectedDateRecordsProvider);
  LeaderboardService.syncFromLocal();
}
