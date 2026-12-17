import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../models/title_badge_model.dart';
import '../../providers/settings_providers.dart';
import '../../providers/stats_providers.dart';
import '../../services/leaderboard_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';

/// 个人档案与称号卡片：头像、昵称、称号徽章、排行榜开关。
class ProfileCard extends ConsumerStatefulWidget {
  const ProfileCard({super.key});

  @override
  ConsumerState<ProfileCard> createState() => _ProfileCardState();
}

class _ProfileCardState extends ConsumerState<ProfileCard> {
  bool _syncing = false;

  Future<void> _syncNow() async {
    if (_syncing) {
      return;
    }
    setState(() => _syncing = true);
    final ok = await LeaderboardService.syncFromLocal();
    if (!mounted) {
      return;
    }
    setState(() => _syncing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? '已同步到云端' : '同步失败，请检查网络')),
    );
  }

  Future<void> _pickAvatar() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 85,
    );
    if (picked == null) {
      return;
    }
    try {
      final dir = await getApplicationDocumentsDirectory();
      final ext = p.extension(picked.path).isEmpty
          ? 'jpg'
          : p.extension(picked.path).substring(1);
      final name = 'avatar_${DateTime.now().millisecondsSinceEpoch}.$ext';
      final dest = p.join(dir.path, name);
      await File(picked.path).copy(dest);

      final old = ref.read(avatarPathProvider).valueOrNull ?? '';
      if (old.isNotEmpty) {
        try {
          final f = File(old);
          if (await f.exists()) {
            await f.delete();
          }
        } catch (_) {}
      }
      await saveAvatarPath(ref, dest);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('头像保存失败：$e')),
        );
      }
    }
  }

  Future<void> _editNickname(String current) async {
    final controller = TextEditingController(text: current);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('修改昵称'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 12,
          decoration: const InputDecoration(hintText: '请输入昵称'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null && result.isNotEmpty && mounted) {
      await saveNickname(ref, result);
    }
  }

  void _showBadgeList() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('称号等级'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final b in TitleBadgeModel.levels)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: b.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  title: Text(b.title, style: AppTextStyles.body),
                  trailing: Text(
                    b.unlockHint,
                    style: AppTextStyles.hint,
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nickname = ref.watch(nicknameProvider).valueOrNull ?? '加载中…';
    final avatarPath = ref.watch(avatarPathProvider).valueOrNull ?? '';
    final optIn = ref.watch(optInLeaderboardProvider).valueOrNull ?? false;
    final streak = ref.watch(streakDaysProvider).valueOrNull ?? 0;
    final flyStreak = ref.watch(flyStreakDaysProvider).valueOrNull ?? 0;
    final badge = TitleBadgeModel.badgeFor(streak);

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
            Row(
              children: [
                _avatar(avatarPath),
                const SizedBox(width: AppDimens.spacingMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              nickname,
                              style: AppTextStyles.sectionTitle.copyWith(
                                fontSize: 18,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: AppDimens.spacingXs),
                          GestureDetector(
                            onTap: () => _editNickname(nickname),
                            child: const Icon(
                              Icons.edit_outlined,
                              size: 16,
                              color: AppColors.textHint,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppDimens.spacingSm),
                      _badgeCapsule(badge, streak),
                      const SizedBox(height: AppDimens.spacingXs),
                      Text(
                        '已连续自律 $streak 天 · 连续起飞 $flyStreak 天',
                        style: AppTextStyles.hint,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimens.spacingMd),
            const Divider(height: 1, color: AppColors.divider),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: optIn,
              onChanged: (v) => saveOptInLeaderboard(ref, v),
              title: const Text(
                '参与匿名排行榜',
                style: AppTextStyles.body,
              ),
              subtitle: const Text(
                '仅上传昵称、称号与连续天数',
                style: AppTextStyles.hint,
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _syncing ? null : _syncNow,
                icon: _syncing
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.cloud_sync_outlined, size: 16),
                label: Text(_syncing ? '同步中…' : '同步到云端'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _avatar(String path) {
    final hasAvatar = path.isNotEmpty;
    return GestureDetector(
      onTap: _pickAvatar,
      child: CircleAvatar(
        radius: 32,
        backgroundColor: AppColors.primaryLight,
        backgroundImage: hasAvatar ? FileImage(File(path)) : null,
        child: hasAvatar
            ? null
            : const Icon(
                Icons.self_improvement,
                color: AppColors.primary,
                size: 32,
              ),
      ),
    );
  }

  Widget _badgeCapsule(TitleBadge badge, int streak) {
    return GestureDetector(
      onTap: _showBadgeList,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimens.spacingSm,
          vertical: 4,
        ),
        decoration: BoxDecoration(
          color: badge.color,
          borderRadius: BorderRadius.circular(AppDimens.radiusSmall),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.emoji_events, size: 14, color: Colors.white),
            const SizedBox(width: AppDimens.spacingXs),
            Text(
              badge.title,
              style: AppTextStyles.chipLabel.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
