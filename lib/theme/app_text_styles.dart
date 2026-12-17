import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// 全局文本样式常量。
class AppTextStyles {
  AppTextStyles._();

  /// 区块标题。
  static const TextStyle sectionTitle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  /// 正文。
  static const TextStyle body = TextStyle(
    fontSize: 14,
    color: AppColors.textPrimary,
  );

  /// 次要正文。
  static const TextStyle bodySecondary = TextStyle(
    fontSize: 13,
    color: AppColors.textSecondary,
  );

  /// 占位/提示。
  static const TextStyle hint = TextStyle(
    fontSize: 12,
    color: AppColors.textHint,
  );

  /// 周历星期标签。
  static const TextStyle dayLabel = TextStyle(
    fontSize: 11,
    color: AppColors.textSecondary,
  );

  /// 周历日期数字（颜色随选中状态变化，用 copyWith 覆盖）。
  static const TextStyle dayNumber = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,
  );

  /// 计步器数值。
  static const TextStyle counterValue = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  /// 圆环中心大数字。
  static const TextStyle ringCount = TextStyle(
    fontSize: 40,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );

  /// 圆环中心说明文字。
  static const TextStyle ringCaption = TextStyle(
    fontSize: 13,
    color: AppColors.textSecondary,
  );

  /// 芯片标签（颜色随选中状态变化，用 copyWith 覆盖）。
  static const TextStyle chipLabel = TextStyle(fontSize: 13);

  /// 记录条目标识字符。
  static const TextStyle avatarLabel = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );

  /// 图表坐标轴标签。
  static const TextStyle chartLabel = TextStyle(
    fontSize: 10,
    color: AppColors.textHint,
  );
}
