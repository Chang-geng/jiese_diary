import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/plan_model.dart';
import '../../models/record_model.dart';
import '../../providers/record_providers.dart';
import '../../providers/settings_providers.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/calendar_bar.dart';
import '../../widgets/plan_detail_dialog.dart';
import '../../widgets/progress_ring.dart';
import 'record_edit_sheet.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _successPrompted = false;

  @override
  Widget build(BuildContext context) {
    ref.listen(planProvider, _onPlanChanged);
    final selectedDate = ref.watch(selectedDateProvider);
    final countAsync = ref.watch(selectedDateCountProvider);
    final recordsAsync = ref.watch(selectedDateRecordsProvider);
    final limit = ref.watch(limitConfigProvider).valueOrNull?.limit ?? 10;
    final plan = ref.watch(planProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text(_titleFor(selectedDate)),
        actions: [
          if (kDebugMode)
            IconButton(
              tooltip: '生成演示数据',
              icon: const Icon(Icons.auto_awesome),
              onPressed: () => generateMockData(ref),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => _openRecordSheet(context, ref),
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppDimens.pagePadding,
          AppDimens.spacingSm,
          AppDimens.pagePadding,
          96,
        ),
        children: [
          const CalendarBar(),
          if (plan != null) ...[
            const SizedBox(height: AppDimens.spacingSm),
            _PlanBanner(plan: plan, count: countAsync.valueOrNull ?? 0),
          ],
          const SizedBox(height: AppDimens.spacingLg),
          Card(
            color: AppColors.card,
            elevation: 0,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimens.radiusCard),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppDimens.cardPadding),
              child: Center(
                child: countAsync.when(
                  data: (count) => ProgressRing(
                    progress: limit == 0 ? 0 : count / limit,
                    count: count,
                    limit: limit,
                    size: AppDimens.ringSize,
                    strokeWidth: AppDimens.ringStrokeWidth,
                  ),
                  loading: () => const SizedBox(
                    height: AppDimens.ringSize,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (error, stackTrace) => const SizedBox(
                    height: AppDimens.ringSize,
                    child: Center(child: Text('加载失败')),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppDimens.spacingLg),
          const Text('最近记录', style: AppTextStyles.sectionTitle),
          const SizedBox(height: AppDimens.spacingSm),
          recordsAsync.when(
            data: (records) {
              if (records.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppDimens.spacingLg),
                  child: Center(
                    child: Text('暂无记录，点击右下角 + 添加', style: AppTextStyles.bodySecondary),
                  ),
                );
              }
              return Column(
                children: records
                    .map((r) => _RecordTile(
                          record: r,
                          onTap: () => _openRecordSheet(context, ref, initial: r),
                        ))
                    .toList(),
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: AppDimens.spacingLg),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, stackTrace) => const Padding(
              padding: EdgeInsets.symmetric(vertical: AppDimens.spacingLg),
              child: Center(child: Text('加载失败', style: AppTextStyles.bodySecondary)),
            ),
          ),
        ],
      ),
    );
  }

  String _titleFor(DateTime date) {
    final now = DateTime.now();
    if (date.year == now.year && date.month == now.month && date.day == now.day) {
      return '今日';
    }
    return '${date.month}月${date.day}日';
  }

  void _openRecordSheet(BuildContext context, WidgetRef ref, {RecordModel? initial}) {
    final screenHeight = MediaQuery.of(context).size.height;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimens.radiusLarge)),
      ),
      builder: (_) => SizedBox(
        height: screenHeight * 2 / 3,
        child: RecordEditSheet(
          date: ref.read(selectedDateProvider),
          initial: initial,
        ),
      ),
    );
  }

  void _onPlanChanged(
    AsyncValue<PlanModel?>? previous,
    AsyncValue<PlanModel?> next,
  ) {
    if (_successPrompted) return;
    final plan = next.valueOrNull;
    if (plan == null || plan.failed || plan.succeeded) return;
    if (plan.isActive(DateTime.now())) return;
    _successPrompted = true;
    Future<void>(() async {
      final succeeded = await checkPlanSuccess(ref);
      if (succeeded != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('🎉 计划成功！已坚持 ${succeeded.targetDays} 天')),
        );
      }
    });
  }
}

class _PlanBanner extends ConsumerWidget {
  final PlanModel plan;
  final int count;

  const _PlanBanner({required this.plan, required this.count});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final failed = plan.failed;
    final succeeded = plan.succeeded;
    final statusColor = failed
        ? AppColors.danger
        : (succeeded ? AppColors.success : AppColors.primary);
    final icon = failed
        ? Icons.error_outline
        : (succeeded ? Icons.emoji_events_outlined : Icons.flag_outlined);
    final title = failed
        ? '${plan.mode}模式 · 计划失败'
        : succeeded
            ? '${plan.mode}模式 · 计划成功'
            : '${plan.mode}模式 · 第 ${plan.elapsedDays(now)}/${plan.targetDays} 天';
    final subtitle = failed
        ? '次数已超过限额'
        : succeeded
            ? '🎉 恭喜完成计划'
            : (plan.limit > 0 ? '今日 $count / ${plan.limit} 次' : '今日 $count 次');
    return Card(
      color: AppColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
        side: BorderSide(
          color: (failed || succeeded) ? statusColor : AppColors.divider,
          width: (failed || succeeded) ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: () => showPlanDetailDialog(context, ref, plan),
        child: Padding(
          padding: const EdgeInsets.all(AppDimens.cardPadding),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppDimens.radiusMedium),
                ),
                child: Icon(icon, color: statusColor, size: 22),
              ),
              const SizedBox(width: AppDimens.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTextStyles.sectionTitle),
                    const SizedBox(height: 4),
                    Text(subtitle, style: AppTextStyles.bodySecondary),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textHint),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecordTile extends StatelessWidget {
  final RecordModel record;
  final VoidCallback onTap;

  const _RecordTile({required this.record, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tag = record.extraFields['tag'] as String?;
    final hh = record.timestamp.hour.toString().padLeft(2, '0');
    final mm = record.timestamp.minute.toString().padLeft(2, '0');
    return Card(
      color: AppColors.card,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: AppDimens.spacingSm),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
        child: Padding(
          padding: const EdgeInsets.all(AppDimens.cardPadding),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(AppDimens.radiusMedium),
                ),
                child: Text(tag?.substring(0, 1) ?? '记', style: AppTextStyles.avatarLabel),
              ),
              const SizedBox(width: AppDimens.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (tag != null) Text(tag, style: AppTextStyles.body),
                        const SizedBox(width: AppDimens.spacingSm),
                        Text('×${record.count}', style: AppTextStyles.bodySecondary),
                        const Spacer(),
                        Text('$hh:$mm', style: AppTextStyles.hint),
                      ],
                    ),
                    if (record.note.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        record.note,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySecondary,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
