import 'package:material_ui/material_ui.dart';

import '../models/record_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';

/// GitHub 风格日历热力图：按颜色深浅展示每日记录次数，
/// 左侧星期标签、上方月份标签、右上角年份。
class HeatmapGrid extends StatelessWidget {
  final List<RecordModel> records;

  /// 展示的周数（列数）。
  final int weeks;

  const HeatmapGrid({super.key, required this.records, this.weeks = 15});

  @override
  Widget build(BuildContext context) {
    final counts = _dailyCounts(records);
    final endDate = _today();
    final monday = endDate.subtract(
      Duration(days: endDate.weekday - 1 + (weeks - 1) * 7),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = 3.0;
            const weekdayColWidth = 18.0;
            const monthRowHeight = 16.0;
            final cell = ((constraints.maxWidth -
                        weekdayColWidth -
                        gap -
                        (weeks - 1) * gap) /
                    weeks)
                .floorToDouble();
            final gridWidth = weeks * cell + (weeks - 1) * gap;
            final gridHeight = 7 * cell + 6 * gap;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 年份（右上角，对齐网格右端）。
                SizedBox(
                  width: weekdayColWidth + gap + gridWidth,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text('${endDate.year} 年', style: AppTextStyles.hint),
                  ),
                ),
                const SizedBox(height: AppDimens.spacingXs),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _weekdayColumn(cell, gap, weekdayColWidth),
                    const SizedBox(width: gap),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _monthLabelRow(cell, gap, monday, gridWidth, monthRowHeight),
                        const SizedBox(height: gap),
                        CustomPaint(
                          size: Size(gridWidth, gridHeight),
                          painter: _HeatmapPainter(
                            cell: cell,
                            gap: gap,
                            counts: counts,
                            weeks: weeks,
                            monday: monday,
                            endDate: endDate,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            );
          },
        ),
        const SizedBox(height: AppDimens.spacingSm),
        _buildLegend(),
      ],
    );
  }

  Widget _weekdayColumn(double cell, double gap, double width) {
    const labels = ['一', '', '三', '', '五', '', ''];
    return SizedBox(
      width: width,
      child: Column(
        children: List.generate(7, (i) {
          return Padding(
            padding: EdgeInsets.only(bottom: i == 6 ? 0 : gap),
            child: SizedBox(
              height: cell,
              child: labels[i].isEmpty
                  ? null
                  : Center(child: Text(labels[i], style: AppTextStyles.hint)),
            ),
          );
        }),
      ),
    );
  }

  Widget _monthLabelRow(
    double cell,
    double gap,
    DateTime monday,
    double gridWidth,
    double rowHeight,
  ) {
    final labels = <Widget>[];
    String? lastKey;
    for (var w = 0; w < weeks; w++) {
      final date = monday.add(Duration(days: w * 7));
      final key = '${date.year}-${date.month}';
      final show = key != lastKey;
      lastKey = key;
      labels.add(
        SizedBox(
          width: w == weeks - 1 ? cell : cell + gap,
          child: show
              ? Text(
                  '${date.month}月',
                  style: AppTextStyles.hint,
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                )
              : null,
        ),
      );
    }
    return SizedBox(
      width: gridWidth,
      height: rowHeight,
      child: Row(children: labels),
    );
  }

  Widget _buildLegend() {
    const colors = <Color>[
      AppColors.heatLevel1,
      AppColors.heatLevel2,
      AppColors.heatLevel3,
      AppColors.heatLevel4,
      AppColors.heatLevel5,
    ];
    return Row(
      children: [
        const Text('少', style: AppTextStyles.hint),
        const SizedBox(width: AppDimens.spacingSm),
        ...colors.map(
          (c) => Padding(
            padding: const EdgeInsets.only(right: 3),
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: c,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppDimens.spacingSm),
        const Text('多', style: AppTextStyles.hint),
      ],
    );
  }

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static Map<int, int> _dailyCounts(List<RecordModel> records) {
    final counts = <int, int>{};
    for (final r in records) {
      final key = _dayKey(r.timestamp);
      counts[key] = (counts[key] ?? 0) + r.count;
    }
    return counts;
  }

  static int _dayKey(DateTime d) => d.year * 10000 + d.month * 100 + d.day;
}

class _HeatmapPainter extends CustomPainter {
  final double cell;
  final double gap;
  final Map<int, int> counts;
  final int weeks;
  final DateTime monday;
  final DateTime endDate;

  const _HeatmapPainter({
    required this.cell,
    required this.gap,
    required this.counts,
    required this.weeks,
    required this.monday,
    required this.endDate,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    final radius = Radius.circular(cell * 0.25);
    for (var w = 0; w < weeks; w++) {
      for (var d = 0; d < 7; d++) {
        final date = monday.add(Duration(days: w * 7 + d));
        if (date.isAfter(endDate)) {
          break;
        }
        final count = counts[_dayKey(date)] ?? 0;
        paint.color = _colorFor(count);
        final rect = Rect.fromLTWH(
          w * (cell + gap),
          d * (cell + gap),
          cell,
          cell,
        );
        canvas.drawRRect(RRect.fromRectAndRadius(rect, radius), paint);
      }
    }
  }

  Color _colorFor(int count) {
    if (count <= 0) {
      return AppColors.heatEmpty;
    }
    if (count == 1) {
      return AppColors.heatLevel1;
    }
    if (count == 2) {
      return AppColors.heatLevel2;
    }
    if (count == 3) {
      return AppColors.heatLevel3;
    }
    if (count == 4) {
      return AppColors.heatLevel4;
    }
    return AppColors.heatLevel5;
  }

  int _dayKey(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

  @override
  bool shouldRepaint(covariant _HeatmapPainter oldDelegate) =>
      oldDelegate.counts != counts ||
      oldDelegate.weeks != weeks ||
      oldDelegate.cell != cell ||
      oldDelegate.monday != monday ||
      oldDelegate.endDate != endDate;
}
