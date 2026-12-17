import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/plan_model.dart';
import '../../providers/settings_providers.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';
import 'create_plan_screen.dart';

/// 我的计划页：展示当前计划，支持创建、修改与删除。
class MyPlansScreen extends ConsumerWidget {
  const MyPlansScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planAsync = ref.watch(planProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('我的计划')),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => _push(context, const CreatePlanScreen()),
        child: const Icon(Icons.add),
      ),
      body: planAsync.when(
        data: (plan) {
          if (plan == null) {
            return const Center(
              child: Text('暂无计划，点击右下角 + 创建', style: AppTextStyles.bodySecondary),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(AppDimens.pagePadding),
            children: [_PlanCard(plan: plan)],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => const Center(
          child: Text('加载失败', style: AppTextStyles.bodySecondary),
        ),
      ),
    );
  }

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }
}

class _PlanCard extends ConsumerWidget {
  final PlanModel plan;
  const _PlanCard({required this.plan});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final failed = plan.failed;
    final succeeded = plan.succeeded;
    final statusColor = failed
        ? AppColors.danger
        : (succeeded ? AppColors.success : AppColors.primary);
    final statusText = failed
        ? '计划失败'
        : (succeeded ? '计划成功' : '进行中');
    return Card(
      color: AppColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
        side: BorderSide(
          color: failed
              ? AppColors.danger
              : (succeeded ? AppColors.success : AppColors.divider),
          width: (failed || succeeded) ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDimens.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('${plan.mode}模式', style: AppTextStyles.sectionTitle),
                const SizedBox(width: AppDimens.spacingSm),
                _statusBadge(statusText, color: statusColor),
              ],
            ),
            const SizedBox(height: AppDimens.spacingMd),
            Text('第 ${plan.elapsedDays(now)} 天 / 共 ${plan.targetDays} 天',
                style: AppTextStyles.body),
            const SizedBox(height: AppDimens.spacingXs),
            Text(
              plan.limit > 0 ? '每日限额 ${plan.limit} 次' : '每日限额 不限',
              style: AppTextStyles.bodySecondary,
            ),
            const SizedBox(height: AppDimens.spacingXs),
            Text(
              plan.totalLimit > 0 ? '计划总限额 ${plan.totalLimit} 次' : '计划总限额 不限',
              style: AppTextStyles.bodySecondary,
            ),
            if (plan.mode == '温和') ...[
              const SizedBox(height: AppDimens.spacingXs),
              Text('允许超限 ${plan.allowance} 次', style: AppTextStyles.bodySecondary),
            ],
            const SizedBox(height: AppDimens.spacingLg),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => CreatePlanScreen(initial: plan),
                      ),
                    ),
                    child: const Text('修改'),
                  ),
                ),
                const SizedBox(width: AppDimens.spacingMd),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: const BorderSide(color: AppColors.danger),
                    ),
                    onPressed: () => _confirmDelete(context, ref),
                    child: const Text('删除'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusBadge(String text, {required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.spacingSm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppDimens.radiusSmall),
      ),
      child: Text(
        text,
        style: AppTextStyles.hint.copyWith(color: color),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除计划'),
        content: const Text('确定要删除当前计划吗？此操作不可恢复。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await deletePlan(ref);
    }
  }
}