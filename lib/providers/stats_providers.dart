import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/record_model.dart';
import '../models/stats_summary.dart';
import '../services/settings_service.dart';
import '../services/stats_calculator.dart';
import 'record_providers.dart';

/// 当前选中的统计周期。
final statsPeriodProvider = StateProvider<StatsPeriod>((ref) => StatsPeriod.week);

/// 聚合统计结果。
final statsProvider = FutureProvider<StatsSummary>((ref) async {
  final records = await ref.watch(allRecordsProvider.future);
  final period = ref.watch(statsPeriodProvider);
  return computeStats(records, period);
});

/// 当前连续自律天数（用于称号与排行榜）。
final streakDaysProvider = FutureProvider<int>((ref) async {
  final records = await ref.watch(allRecordsProvider.future);
  final startDate = await SettingsService.instance.loadStartDate();
  return computeStreakDays(records, startDate: startDate);
});

/// 当前连续起飞天数（连续创建记录的天数，用于魔丸排行榜）。
final flyStreakDaysProvider = FutureProvider<int>((ref) async {
  final records = await ref.watch(allRecordsProvider.future);
  return computeFlyStreakDays(records);
});

/// 按周期聚合统计：总次数、环比涨跌幅、日均、以及各分布数据。
StatsSummary computeStats(List<RecordModel> records, StatsPeriod period) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final start = _startOf(today, period);
  final end = _endOf(start, period);
  final prevEnd = start;
  final prevStart = _previousStart(start, period);

  var total = 0;
  var prevTotal = 0;
  final daily = <int, int>{};
  final monthly = <int, int>{};
  final comfort = <int, int>{};
  final duration = <int, int>{};
  final hourly = <int, int>{};

  for (final r in records) {
    final ts = r.timestamp;
    if (!ts.isBefore(start) && ts.isBefore(end)) {
      total += r.count;
      final dk = dayKey(ts);
      daily[dk] = (daily[dk] ?? 0) + r.count;
      final mk = ts.year * 100 + ts.month;
      monthly[mk] = (monthly[mk] ?? 0) + r.count;
      comfort[r.comfortScore] = (comfort[r.comfortScore] ?? 0) + r.count;
      final db = durationBucket(r.durationMinutes);
      duration[db] = (duration[db] ?? 0) + r.count;
      hourly[ts.hour] = (hourly[ts.hour] ?? 0) + r.count;
    } else if (!ts.isBefore(prevStart) && ts.isBefore(prevEnd)) {
      prevTotal += r.count;
    }
  }

  final trend = _buildTrend(period, start, end, today, daily, monthly);
  final daysElapsed = today.difference(start).inDays + 1;
  final change = prevTotal == 0 ? null : (total - prevTotal) / prevTotal * 100.0;
  final avgPerDay = daysElapsed <= 0 ? 0.0 : total / daysElapsed;

  return StatsSummary(
    totalCount: total,
    changePercent: change,
    avgPerDay: avgPerDay,
    trend: trend,
    comfortDistribution: comfort,
    durationDistribution: duration,
    hourlyDistribution: hourly,
  );
}

DateTime _startOf(DateTime today, StatsPeriod period) {
  switch (period) {
    case StatsPeriod.week:
      return today.subtract(Duration(days: today.weekday - 1));
    case StatsPeriod.month:
      return DateTime(today.year, today.month, 1);
    case StatsPeriod.year:
      return DateTime(today.year, 1, 1);
  }
}

DateTime _endOf(DateTime start, StatsPeriod period) {
  switch (period) {
    case StatsPeriod.week:
      return start.add(const Duration(days: 7));
    case StatsPeriod.month:
      return DateTime(start.year, start.month + 1, 1);
    case StatsPeriod.year:
      return DateTime(start.year + 1, 1, 1);
  }
}

DateTime _previousStart(DateTime start, StatsPeriod period) {
  switch (period) {
    case StatsPeriod.week:
      return start.subtract(const Duration(days: 7));
    case StatsPeriod.month:
      return DateTime(start.year, start.month - 1, 1);
    case StatsPeriod.year:
      return DateTime(start.year - 1, 1, 1);
  }
}

List<StatsPoint> _buildTrend(
  StatsPeriod period,
  DateTime start,
  DateTime end,
  DateTime today,
  Map<int, int> daily,
  Map<int, int> monthly,
) {
  switch (period) {
    case StatsPeriod.week:
      const labels = ['一', '二', '三', '四', '五', '六', '日'];
      return List.generate(7, (i) {
        final d = start.add(Duration(days: i));
        final c = d.isAfter(today) ? 0 : (daily[dayKey(d)] ?? 0);
        return StatsPoint(labels[i], c.toDouble());
      });
    case StatsPeriod.month:
      final totalDays = end.difference(start).inDays;
      return List.generate(totalDays, (i) {
        final d = start.add(Duration(days: i));
        final c = d.isAfter(today) ? 0 : (daily[dayKey(d)] ?? 0);
        final label = (i == 0 || i % 5 == 0) ? '${d.day}' : '';
        return StatsPoint(label, c.toDouble());
      });
    case StatsPeriod.year:
      return List.generate(12, (i) {
        final m = start.month + i;
        return StatsPoint('$m月', (monthly[start.year * 100 + m] ?? 0).toDouble());
      });
  }
}

