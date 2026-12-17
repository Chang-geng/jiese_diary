import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// 称号等级：根据连续自律天数解锁，带等级颜色。
class TitleBadge {
  final String title;
  final Color color;
  final int minDays;

  /// 该等级天数上限（含），null 表示无上限。
  final int? maxDays;

  const TitleBadge({
    required this.title,
    required this.color,
    required this.minDays,
    this.maxDays,
  });

  bool contains(int days) =>
      days >= minDays && (maxDays == null || days <= maxDays!);

  /// 解锁条件描述。
  String get unlockHint => maxDays == null
      ? '连续 $minDays 天及以上'
      : '连续 $minDays - $maxDays 天';
}

/// 称号计算工具类。
class TitleBadgeModel {
  TitleBadgeModel._();

  /// 全部 7 个称号等级（从低到高）。
  static const List<TitleBadge> levels = [
    TitleBadge(
        title: '初心行者', color: AppColors.textHint, minDays: 0, maxDays: 2),
    TitleBadge(
        title: '破晓微光', color: AppColors.heatLevel2, minDays: 3, maxDays: 6),
    TitleBadge(
        title: '持戒新锐', color: AppColors.primary, minDays: 7, maxDays: 13),
    TitleBadge(
        title: '心如止水', color: AppColors.success, minDays: 14, maxDays: 29),
    TitleBadge(
        title: '百炼成钢', color: AppColors.warning, minDays: 30, maxDays: 59),
    TitleBadge(
        title: '守心宗师', color: AppColors.titleLegend, minDays: 60, maxDays: 89),
    TitleBadge(title: '返璞归真', color: AppColors.danger, minDays: 90),
  ];

  /// 根据连续自律天数返回当前称号。
  static TitleBadge badgeFor(int streakDays) {
    return levels.lastWhere(
      (b) => b.contains(streakDays),
      orElse: () => levels.first,
    );
  }
}

/// 魔丸称号等级（连续起飞/破戒天数），用于魔丸排行榜。
class DevilBadge {
  final String title;
  final Color color;
  final int minDays;
  final int? maxDays;

  const DevilBadge({
    required this.title,
    required this.color,
    required this.minDays,
    this.maxDays,
  });

  bool contains(int days) =>
      days >= minDays && (maxDays == null || days <= maxDays!);

  String get unlockHint => maxDays == null
      ? '连续 $minDays 天及以上'
      : '连续 $minDays - $maxDays 天';
}

/// 魔丸称号计算工具类。
class DevilBadgeModel {
  DevilBadgeModel._();

  /// 全部 7 个魔丸称号等级（从低到高）。
  static const List<DevilBadge> levels = [
    DevilBadge(
        title: '清静自持', color: AppColors.textHint, minDays: 0, maxDays: 2),
    DevilBadge(
        title: '心猿初动', color: AppColors.devilHeart, minDays: 3, maxDays: 6),
    DevilBadge(
        title: '魔念滋生', color: AppColors.devilThought, minDays: 7, maxDays: 13),
    DevilBadge(
        title: '走火入魔', color: AppColors.danger, minDays: 14, maxDays: 29),
    DevilBadge(
        title: '魔焰缠身', color: AppColors.devilFlame, minDays: 30, maxDays: 59),
    DevilBadge(
        title: '混世魔丸', color: AppColors.devilPill, minDays: 60, maxDays: 89),
    DevilBadge(title: '无上魔尊', color: AppColors.devilLord, minDays: 90),
  ];

  /// 根据连续起飞天数返回当前魔丸称号。
  static DevilBadge badgeFor(int flyStreakDays) {
    return levels.lastWhere(
      (b) => b.contains(flyStreakDays),
      orElse: () => levels.first,
    );
  }
}
