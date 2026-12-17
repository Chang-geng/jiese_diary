import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/record_providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';

/// 顶部日历：始终显示本周 7 天条，点击下方箭头展开完整月历以跳转任意日期。
class CalendarBar extends ConsumerStatefulWidget {
  const CalendarBar({super.key});

  @override
  ConsumerState<CalendarBar> createState() => _CalendarBarState();
}

class _CalendarBarState extends ConsumerState<CalendarBar> {
  static const List<String> _weekdayLabels = ['日', '一', '二', '三', '四', '五', '六'];

  bool _expanded = false;
  late DateTime _visibleMonth;

  @override
  void initState() {
    super.initState();
    _visibleMonth = _monthOf(DateTime.now());
  }

  DateTime _monthOf(DateTime d) => DateTime(d.year, d.month);

  @override
  Widget build(BuildContext context) {
    final selected = ref.watch(selectedDateProvider);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekStart = selected.subtract(Duration(days: selected.weekday % 7));

    return Column(
      children: [
        Row(
          children: List.generate(7, (i) {
            final day = weekStart.add(Duration(days: i));
            return Expanded(child: _dayTab(day, selected, today));
          }),
        ),
        InkWell(
          onTap: () => setState(() {
            _expanded = !_expanded;
            if (_expanded) {
              _visibleMonth = _monthOf(selected);
            }
          }),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppDimens.spacingXs),
            child: Icon(
              _expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
              color: AppColors.textSecondary,
              size: 24,
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          child: _expanded
              ? Padding(
                  padding: const EdgeInsets.only(top: AppDimens.spacingSm),
                  child: Column(
                    children: [
                      _monthNav(),
                      const SizedBox(height: AppDimens.spacingSm),
                      _weekdayHeader(),
                      _dayGrid(selected, today),
                    ],
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _dayTab(DateTime day, DateTime selected, DateTime today) {
    final isSelected = _sameDay(day, selected);
    final isToday = _sameDay(day, today);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => ref.read(selectedDateProvider.notifier).state = day,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppDimens.spacingXs),
        child: Column(
          children: [
            Text(_weekdayLabels[day.weekday % 7], style: AppTextStyles.dayLabel),
            const SizedBox(height: AppDimens.spacingXs),
            Container(
              width: AppDimens.dayCircleSize,
              height: AppDimens.weekDayRectHeight,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(AppDimens.radiusSmall),
              ),
              child: Text(
                '${day.day}',
                style: AppTextStyles.dayNumber.copyWith(
                  color: isSelected
                      ? Colors.white
                      : (isToday ? AppColors.primary : AppColors.textPrimary),
                  fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _monthNav() {
    final prev = DateTime(_visibleMonth.year, _visibleMonth.month - 1);
    final next = DateTime(_visibleMonth.year, _visibleMonth.month + 1);
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          color: AppColors.primary,
          onPressed: () => setState(() => _visibleMonth = prev),
        ),
        Expanded(
          child: Text(
            '${_visibleMonth.year}年${_visibleMonth.month}月',
            textAlign: TextAlign.center,
            style: AppTextStyles.sectionTitle,
          ),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          color: AppColors.primary,
          onPressed: () => setState(() => _visibleMonth = next),
        ),
      ],
    );
  }

  Widget _weekdayHeader() {
    return Row(
      children: _weekdayLabels
          .map((w) => Expanded(
                child: Center(child: Text(w, style: AppTextStyles.dayLabel)),
              ))
          .toList(),
    );
  }

  Widget _dayGrid(DateTime selected, DateTime today) {
    final daysInMonth =
        DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0).day;
    final leadingBlanks =
        DateTime(_visibleMonth.year, _visibleMonth.month, 1).weekday % 7;
    final cells = <Widget>[];

    for (var i = 0; i < leadingBlanks; i++) {
      cells.add(const SizedBox());
    }
    for (var d = 1; d <= daysInMonth; d++) {
      final date = DateTime(_visibleMonth.year, _visibleMonth.month, d);
      cells.add(_dayCell(date, selected, today));
    }
    while (cells.length % 7 != 0) {
      cells.add(const SizedBox());
    }

    final rows = <Widget>[];
    for (var i = 0; i < cells.length; i += 7) {
      rows.add(
        Row(
          children: [
            for (final cell in cells.sublist(i, math.min(i + 7, cells.length)))
              Expanded(child: cell),
          ],
        ),
      );
    }
    return Column(children: rows);
  }

  Widget _dayCell(DateTime date, DateTime selected, DateTime today) {
    final isSelected = _sameDay(date, selected);
    final isToday = _sameDay(date, today);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        ref.read(selectedDateProvider.notifier).state = date;
        setState(() => _expanded = false);
      },
      child: SizedBox(
        height: AppDimens.calendarDayCellHeight,
        child: Center(
          child: Container(
            width: AppDimens.dayCircleSize,
            height: AppDimens.dayCircleSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelected ? AppColors.primary : Colors.transparent,
              shape: BoxShape.circle,
            ),
            child: Text(
              '${date.day}',
              style: AppTextStyles.dayNumber.copyWith(
                color: isSelected
                    ? Colors.white
                    : (isToday ? AppColors.primary : AppColors.textPrimary),
                fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
