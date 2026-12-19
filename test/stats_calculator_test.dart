import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_app/models/record_model.dart';
import 'package:rhythm_app/services/stats_calculator.dart';

void main() {
  DateTime day(int offset) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day).add(Duration(days: offset));
  }

  RecordModel recordOn(int offset) => RecordModel(timestamp: day(offset));

  group('computeStreakDays（连续自律天数）', () {
    test('从未破戒且无锚点 → 0', () {
      expect(computeStreakDays(const []), 0);
    });

    test('从未破戒但有起始日期 → 按起始日累计', () {
      final start = DateTime.now().subtract(const Duration(days: 5));
      expect(computeStreakDays(const [], startDate: start), 5);
    });

    test('今天破戒 → 0', () {
      expect(computeStreakDays([recordOn(0)]), 0);
    });

    test('昨天破戒、今天自律 → 1', () {
      expect(computeStreakDays([recordOn(-1)]), 1);
    });

    test('3 天前破戒、之后自律 → 3', () {
      expect(computeStreakDays([recordOn(-3)]), 3);
    });

    test('多次破戒取最近一次为锚点', () {
      expect(computeStreakDays([recordOn(-5), recordOn(-2)]), 2);
    });
  });

  group('computeFlyStreakDays（连续起飞天数）', () {
    test('无记录 → 0', () {
      expect(computeFlyStreakDays(const []), 0);
    });

    test('今天有记录 → 1', () {
      expect(computeFlyStreakDays([recordOn(0)]), 1);
    });

    test('今天无记录、昨天有 → 1', () {
      expect(computeFlyStreakDays([recordOn(-1)]), 1);
    });

    test('连续两天有记录 → 2', () {
      expect(computeFlyStreakDays([recordOn(0), recordOn(-1)]), 2);
    });
  });
}
