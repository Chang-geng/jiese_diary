import '../models/record_model.dart';

/// 日期键（用于按天聚合）。
int dayKey(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

/// 计算连续自律天数：连续「未破戒」的天数。
///
/// 本应用记录一次即视为破戒，因此：
/// - 今天有记录（破戒）时为 0；
/// - 否则从今天向前数，直到遇到最近一次破戒日期为止。
/// - 从未破戒时以 [startDate] 为锚点（起始日视为第 0 天）；
///   未提供 [startDate] 时保守计为 0。
int computeStreakDays(List<RecordModel> records, {DateTime? startDate}) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final relapseDays = <int>{};
  for (final r in records) {
    relapseDays.add(dayKey(r.timestamp));
  }
  if (relapseDays.isEmpty) {
    if (startDate == null) {
      return 0;
    }
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final diff = today.difference(start).inDays;
    return diff < 0 ? 0 : diff;
  }
  var streak = 0;
  var cursor = today;
  while (!relapseDays.contains(dayKey(cursor))) {
    streak++;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return streak;
}

/// 计算连续起飞天数：连续「创建记录（破戒）」的天数。
/// 今天无记录则从昨天向前数连续有记录的天数。
int computeFlyStreakDays(List<RecordModel> records) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final days = <int>{};
  for (final r in records) {
    days.add(dayKey(r.timestamp));
  }
  var cursor = today;
  if (!days.contains(dayKey(today))) {
    cursor = today.subtract(const Duration(days: 1));
  }
  var streak = 0;
  while (days.contains(dayKey(cursor))) {
    streak++;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return streak;
}
