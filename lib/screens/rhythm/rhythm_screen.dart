import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/record_providers.dart';
import '../../providers/settings_providers.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/heatmap_grid.dart';
import 'data_management_screen.dart';
import 'field_management_screen.dart';
import 'leaderboard_screen.dart';
import 'limit_settings_screen.dart';
import 'my_plans_screen.dart';

/// 节律页：活跃度热力图 + 限额设置 / 计划模式 / 记录字段入口。
class RhythmScreen extends ConsumerWidget {
  const RhythmScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allRecords = ref.watch(allRecordsProvider);
    final plan = ref.watch(planProvider).valueOrNull;
    final now = DateTime.now();
    final planSubtitle = plan == null
        ? '暂未创建计划'
        : plan.failed
            ? '${plan.mode}模式 · 计划失败'
            : plan.succeeded
                ? '${plan.mode}模式 · 计划成功'
                : '${plan.mode}模式 · 第 ${plan.elapsedDays(now)}/${plan.targetDays} 天';
    return Scaffold(
      appBar: AppBar(title: const Text('节律')),
      body: ListView(
        padding: const EdgeInsets.all(AppDimens.pagePadding),
        children: [
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('近 15 周活跃度', style: AppTextStyles.sectionTitle),
                const SizedBox(height: AppDimens.spacingMd),
                allRecords.when(
                  data: (records) => HeatmapGrid(records: records),
                  loading: () => const SizedBox(
                    height: 120,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (error, stackTrace) => const SizedBox(
                    height: 120,
                    child: Center(
                      child: Text('加载失败', style: AppTextStyles.bodySecondary),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimens.spacingMd),
          _LeaderboardCard(
            onTap: () => _push(context, const LeaderboardScreen()),
          ),
          const SizedBox(height: AppDimens.spacingMd),
          _NavCard(
            icon: Icons.tune,
            title: '限额设置',
            subtitle: '统计周期与次数上限',
            onTap: () => _push(context, const LimitSettingsScreen()),
          ),
          const SizedBox(height: AppDimens.spacingSm),
          _NavCard(
            icon: Icons.flag_outlined,
            title: '我的计划',
            subtitle: planSubtitle,
            onTap: () => _push(context, const MyPlansScreen()),
          ),
          const SizedBox(height: AppDimens.spacingSm),
          _NavCard(
            icon: Icons.view_list_outlined,
            title: '记录字段',
            subtitle: '自定义记录页显示字段',
            onTap: () => _push(context, const FieldManagementScreen()),
          ),
          const SizedBox(height: AppDimens.spacingSm),
          _NavCard(
            icon: Icons.backup_outlined,
            title: '数据管理',
            subtitle: '备份与恢复本地数据',
            onTap: () => _push(context, const DataManagementScreen()),
          ),
        ],
      ),
    );
  }

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }
}

class _LeaderboardCard extends StatelessWidget {
  final VoidCallback onTap;
  const _LeaderboardCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.primary,
      elevation: 0,
      margin: EdgeInsets.zero,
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
              const Icon(Icons.emoji_events, color: Colors.white, size: 32),
              const SizedBox(width: AppDimens.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '排行榜',
                      style: AppTextStyles.sectionTitle.copyWith(
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '自律榜与魔丸榜，看看大家的连续天数',
                      style: AppTextStyles.bodySecondary.copyWith(
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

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
        child: child,
      ),
    );
  }
}

class _NavCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _NavCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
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
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(AppDimens.radiusMedium),
                ),
                child: Icon(icon, color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: AppDimens.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTextStyles.sectionTitle),
                    const SizedBox(height: 2),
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
