import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/stats_summary.dart';
import '../../providers/stats_providers.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/bar_chart_widget.dart';

/// 数据洞察看板：周/月/年维度切换 + 总次数/日均/环比 + 分布图表。
///
/// 作为无 Scaffold 的内容区块，供「我的」页嵌入复用（外层 ListView 负责滚动）。
class InsightsSection extends ConsumerWidget {
  const InsightsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = ref.watch(statsPeriodProvider);
    final statsAsync = ref.watch(statsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('数据洞察', style: AppTextStyles.sectionTitle),
        const SizedBox(height: AppDimens.spacingSm),
        SegmentedButton<StatsPeriod>(
          segments: const [
            ButtonSegment(value: StatsPeriod.week, label: Text('周')),
            ButtonSegment(value: StatsPeriod.month, label: Text('月')),
            ButtonSegment(value: StatsPeriod.year, label: Text('年')),
          ],
          selected: {period},
          onSelectionChanged: (selection) {
            ref.read(statsPeriodProvider.notifier).state = selection.first;
          },
        ),
        const SizedBox(height: AppDimens.spacingMd),
        statsAsync.when(
          data: (s) => Column(
            children: [
              _SummaryCard(summary: s),
              const SizedBox(height: AppDimens.spacingMd),
              _ChartCard(
                title: '日期趋势',
                child: BarChart(
                  values: s.trend.map((p) => p.value).toList(),
                  labels: s.trend.map((p) => p.label).toList(),
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: AppDimens.spacingMd),
              _ChartCard(
                title: '舒适度分布',
                child: BarChart(
                  values: List.generate(
                    5,
                    (i) => (s.comfortDistribution[i + 1] ?? 0).toDouble(),
                  ),
                  labels: const ['1', '2', '3', '4', '5'],
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: AppDimens.spacingMd),
              _ChartCard(
                title: '持续时间分布（分钟）',
                child: BarChart(
                  values: List.generate(
                    5,
                    (i) => (s.durationDistribution[i] ?? 0).toDouble(),
                  ),
                  labels: kDurationBucketLabels,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: AppDimens.spacingMd),
              _ChartCard(
                title: '24 小时时段分布',
                child: BarChart(
                  values: List.generate(
                    24,
                    (i) => (s.hourlyDistribution[i] ?? 0).toDouble(),
                  ),
                  labels: List.generate(24, (i) => i % 4 == 0 ? '$i' : ''),
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: AppDimens.spacingXl),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, stackTrace) => const Padding(
            padding: EdgeInsets.symmetric(vertical: AppDimens.spacingXl),
            child: Center(
              child: Text('加载失败', style: AppTextStyles.bodySecondary),
            ),
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final StatsSummary summary;
  const _SummaryCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppDimens.cardPadding),
        child: Row(
          children: [
            Expanded(
              child: _stat('总次数', '${summary.totalCount}', AppColors.textPrimary),
            ),
            Expanded(
              child: _stat('日均', summary.avgPerDay.toStringAsFixed(1), AppColors.textPrimary),
            ),
            Expanded(
              child: _stat('环比', _changeText(summary.changePercent), _changeColor(summary.changePercent)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: AppTextStyles.sectionTitle.copyWith(color: color)),
        const SizedBox(height: 4),
        Text(label, style: AppTextStyles.hint),
      ],
    );
  }

  String _changeText(double? percent) {
    if (percent == null) {
      return '—';
    }
    final arrow = percent >= 0 ? '↗' : '↘';
    return '$arrow ${percent.abs().toStringAsFixed(1)}%';
  }

  Color _changeColor(double? percent) {
    if (percent == null) {
      return AppColors.textHint;
    }
    return percent >= 0 ? AppColors.success : AppColors.danger;
  }
}

class _ChartCard extends StatelessWidget {
  final String title;
  final Widget child;
  const _ChartCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDimens.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppTextStyles.sectionTitle),
            const SizedBox(height: AppDimens.spacingMd),
            child,
          ],
        ),
      ),
    );
  }
}
