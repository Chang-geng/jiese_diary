import 'package:material_ui/material_ui.dart';

/// 全局配色常量。
///
/// 视觉基调：极简清爽卡片式，浅灰背景 + 纯白大圆角卡片，
/// 主色调为低饱和天蓝色。
class AppColors {
  AppColors._();

  /// 主色调：低饱和天蓝色。
  static const Color primary = Color(0xFF5B9DF9);

  /// 主色调浅色变体，用于选中指示器、浅色背景等。
  static const Color primaryLight = Color(0xFFDCE9FD);

  /// 页面浅灰背景。
  static const Color background = Color(0xFFF5F7FA);

  /// 卡片纯白。
  static const Color card = Color(0xFFFFFFFF);

  /// 主文本颜色。
  static const Color textPrimary = Color(0xFF1F2933);

  /// 次要文本颜色。
  static const Color textSecondary = Color(0xFF6B7280);

  /// 占位/提示文本颜色。
  static const Color textHint = Color(0xFF9CA3AF);

  /// 分隔线与边框。
  static const Color divider = Color(0xFFEDF0F4);

  /// 成功/正向语义色。
  static const Color success = Color(0xFF34C759);

  /// 警告语义色。
  static const Color warning = Color(0xFFFFB020);

  /// 危险/负向语义色。
  static const Color danger = Color(0xFFF56C6C);

  /// 称号「守心宗师」等级色。
  static const Color titleLegend = Color(0xFF9B6BF2);

  /// 排行榜奖牌色。
  static const Color rankGold = Color(0xFFF5B301);
  static const Color rankSilver = Color(0xFFA7B0BE);
  static const Color rankBronze = Color(0xFFCD7F32);

  /// 魔丸称号等级色（不自律/连续起飞）。
  static const Color devilHeart = Color(0xFFF0A0B0);
  static const Color devilThought = Color(0xFFFF8A65);
  static const Color devilFlame = Color(0xFFE05252);
  static const Color devilPill = Color(0xFFB44BD6);
  static const Color devilLord = Color(0xFF7B2FBE);

  /// 热力图颜色阶梯（少 -> 多）。
  static const Color heatEmpty = Color(0xFFEDF0F4);
  static const Color heatLevel1 = Color(0xFFDCE9FD);
  static const Color heatLevel2 = Color(0xFFAECBFB);
  static const Color heatLevel3 = Color(0xFF7BAEF8);
  static const Color heatLevel4 = Color(0xFF5B9DF9);
  static const Color heatLevel5 = Color(0xFF3E7FD6);
}
