import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/record_providers.dart';
import '../../providers/settings_providers.dart';
import '../../providers/stats_providers.dart';
import '../../services/backup_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';
import '../calm/image_api_settings_screen.dart';

class DataManagementScreen extends ConsumerStatefulWidget {
  const DataManagementScreen({super.key});

  @override
  ConsumerState<DataManagementScreen> createState() =>
      _DataManagementScreenState();
}

class _DataManagementScreenState extends ConsumerState<DataManagementScreen> {
  final BackupService _backup = BackupService.instance;
  bool _exporting = false;

  Future<void> _export() async {
    setState(() => _exporting = true);
    try {
      await _backup.exportBackup();
    } catch (e) {
      if (mounted) _showSnack('导出失败：$e');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _import() async {
    try {
      final data = await _backup.pickBackup();
      if (data == null || !mounted) return;
      final choice = await _showRestoreDialog(data);
      if (choice == null || !mounted) return;
      final merge = choice == 'merge';
      final written = await _backup.restoreBackup(data, merge: merge);
      if (!mounted) return;
      _refreshAll();
      _showSnack('已恢复 $written 条记录');
    } catch (e) {
      if (mounted) _showSnack('恢复失败：$e');
    }
  }

  Future<void> _clearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('清空全部本地记录'),
        content: const Text('此操作将删除所有记录且不可恢复，确定继续吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('确认清空'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(databaseProvider).clearAllRecords();
    if (!mounted) return;
    _refreshAll();
    _showSnack('已清空全部本地记录');
  }

  Future<String?> _showRestoreDialog(BackupData data) {
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('恢复备份'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('备份时间：${_formatTime(data.exportedAt)}',
                style: AppTextStyles.body),
            Text('记录条数：${data.records.length} 条',
                style: AppTextStyles.body),
            const SizedBox(height: AppDimens.spacingSm),
            const Text('请选择恢复方式', style: AppTextStyles.bodySecondary),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('merge'),
            child: const Text('合并去重导入'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('overwrite'),
            child: const Text('清空并覆盖'),
          ),
        ],
      ),
    );
  }

  void _refreshAll() {
    ref.invalidate(allRecordsProvider);
    ref.invalidate(selectedDateRecordsProvider);
    ref.invalidate(selectedDateCountProvider);
    ref.invalidate(statsProvider);
    ref.invalidate(fieldConfigsProvider);
    ref.invalidate(limitConfigProvider);
    ref.invalidate(planProvider);
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatTime(DateTime? d) {
    if (d == null) return '未知';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)} '
        '${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('数据管理')),
      body: ListView(
        padding: const EdgeInsets.all(AppDimens.pagePadding),
        children: [
          const Text(
            '将记录与配置导出为 JSON 备份文件，或从备份文件恢复数据。',
            style: AppTextStyles.bodySecondary,
          ),
          const SizedBox(height: AppDimens.spacingMd),
          _actionCard(
            icon: Icons.upload_file,
            title: '导出本地备份',
            subtitle: '生成 JSON 文件并通过系统分享保存',
            trailing: _exporting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.chevron_right, color: AppColors.textHint),
            onTap: _exporting ? null : _export,
          ),
          const SizedBox(height: AppDimens.spacingSm),
          _actionCard(
            icon: Icons.download,
            title: '从备份文件恢复',
            subtitle: '选择 .json 备份文件导入',
            trailing: const Icon(Icons.chevron_right, color: AppColors.textHint),
            onTap: _import,
          ),
          const SizedBox(height: AppDimens.spacingSm),
          _actionCard(
            icon: Icons.photo_library_outlined,
            title: '图库接口设置',
            subtitle: '配置静心图库 API 地址与目录',
            trailing: const Icon(Icons.chevron_right, color: AppColors.textHint),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ImageApiSettingsScreen(),
              ),
            ),
          ),
          const SizedBox(height: AppDimens.spacingSm),
          _actionCard(
            icon: Icons.delete_forever_outlined,
            title: '清空全部本地记录',
            subtitle: '删除所有记录（不可恢复）',
            trailing: const Icon(Icons.chevron_right, color: AppColors.textHint),
            onTap: _clearAll,
            danger: true,
          ),
        ],
      ),
    );
  }

  Widget _actionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget trailing,
    required VoidCallback? onTap,
    bool danger = false,
  }) {
    final iconColor = danger ? AppColors.danger : AppColors.primary;
    final iconBg =
        danger ? AppColors.danger.withValues(alpha: 0.1) : AppColors.primaryLight;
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
                  color: iconBg,
                  borderRadius: BorderRadius.circular(AppDimens.radiusMedium),
                ),
                child: Icon(icon, color: iconColor, size: 22),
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
              trailing,
            ],
          ),
        ),
      ),
    );
  }
}
