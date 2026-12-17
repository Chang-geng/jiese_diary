import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/plan_model.dart';
import '../providers/record_providers.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';

/// 弹出计划详情：计划期间总次数、单日最多次数、温和模式超限次数、超限日期。
Future<void> showPlanDetailDialog(
  BuildContext context,
  WidgetRef ref,
  PlanModel plan,
) {
  return showDialog<void>(
    context: context,
    builder: (_) => _PlanDetailDialog(plan: plan),
  );
}

class _PlanDetailDialog extends ConsumerStatefulWidget {
  final PlanModel plan;
  const _PlanDetailDialog({required this.plan});

  @override
  ConsumerState<_PlanDetailDialog> createState() => _PlanDetailDialogState();
}

class _PlanStats {
  final int totalCount;
  final int maxDailyCount;
  final int exceededCount;
  final List<String> exceededDates;

  const _PlanStats(
      this.totalCount, this.maxDailyCount, this.exceededCount, this.exceededDates);
}

class _PlanDetailDialogState extends ConsumerState<_PlanDetailDialog> {
  _PlanStats? _stats;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final plan = widget.plan;
    final db = ref.read(databaseProvider);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = plan.startDate;
    final records =
        await db.getRecordsBetween(start, today.add(const Duration(days: 1)));

    final byDay = <DateTime, int>{};
    for (final r in records) {
      final d = DateTime(r.timestamp.year, r.timestamp.month, r.timestamp.day);
      byDay[d] = (byDay[d] ?? 0) + r.count;
    }

    var totalCount = 0;
    var maxDailyCount = 0;
    for (final c in byDay.values) {
      totalCount += c;
      if (c > maxDailyCount) {
        maxDailyCount = c;
      }
    }

    final exceeded = <DateTime>[];
    var exceededCount = 0;
    if (plan.limit > 0) {
      byDay.forEach((d, c) {
        if (c > plan.limit) {
          exceeded.add(d);
          exceededCount += c - plan.limit;
        }
      });
    }
    exceeded.sort();
    final dates = exceeded.map((d) => '${d.month}月${d.day}日').toList();

    if (mounted) {
      setState(() => _stats =
          _PlanStats(totalCount, maxDailyCount, exceededCount, dates));
    }
  }

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final now = DateTime.now();
    final stats = _stats;
    return AlertDialog(
      title: Text(
        '${plan.mode}模式 · 第 ${plan.elapsedDays(now)}/${plan.targetDays} 天',
      ),
      content: stats == null
          ? const SizedBox(
              height: 96,
              child: Center(child: CircularProgressIndicator()),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _row('计划期间起飞次数', '${stats.totalCount} 次'),
                _row('单日最多起飞次数', '${stats.maxDailyCount} 次'),
                if (plan.mode == '温和')
                  _row(
                    '已超限次数',
                    plan.limit <= 0 ? '未设置每日限额' : '${stats.exceededCount} 次',
                  ),
                _row(
                  '超限日期',
                  plan.limit <= 0
                      ? '未设置每日限额'
                      : (stats.exceededDates.isEmpty
                          ? '无'
                          : stats.exceededDates.join('、')),
                ),
              ],
            ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('关闭'),
        ),
      ],
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.bodySecondary),
          const SizedBox(width: AppDimens.spacingMd),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTextStyles.body,
            ),
          ),
        ],
      ),
    );
  }
}
