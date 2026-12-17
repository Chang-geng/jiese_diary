/// 统计周期。
enum StatsPeriod { week, month, year }

/// 趋势图数据点。
class StatsPoint {
  final String label;
  final double value;
  const StatsPoint(this.label, this.value);
}

/// 洞察聚合统计结果。
class StatsSummary {
  /// 本期总次数。
  final int totalCount;

  /// 环比上期涨跌幅（百分比），null 表示无上期数据。
  final double? changePercent;

  /// 日均次数。
  final double avgPerDay;

  /// 日期趋势数据点。
  final List<StatsPoint> trend;

  /// 舒适度分布（评分 -> 次数）。
  final Map<int, int> comfortDistribution;

  /// 持续时间分布（档位 -> 次数）。
  final Map<int, int> durationDistribution;

  /// 24 小时时段分布（小时 -> 次数）。
  final Map<int, int> hourlyDistribution;

  const StatsSummary({
    required this.totalCount,
    required this.changePercent,
    required this.avgPerDay,
    required this.trend,
    required this.comfortDistribution,
    required this.durationDistribution,
    required this.hourlyDistribution,
  });
}

/// 时长分布档位标签。
const List<String> kDurationBucketLabels = ['0-15', '15-30', '30-45', '45-60', '60+'];

/// 时长分档（分钟 -> 档位下标）。
int durationBucket(int minutes) {
  if (minutes <= 15) return 0;
  if (minutes <= 30) return 1;
  if (minutes <= 45) return 2;
  if (minutes <= 60) return 3;
  return 4;
}
