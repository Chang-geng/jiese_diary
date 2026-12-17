import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/field_config_model.dart';
import '../models/plan_model.dart';
import '../models/rhythm_plan_model.dart';
import '../services/leaderboard_service.dart';
import 'record_providers.dart';

/// 自定义字段配置（开关状态）。
final fieldConfigsProvider = FutureProvider<List<FieldConfigModel>>((ref) async {
  return ref.watch(settingsServiceProvider).loadFieldConfigs();
});

/// 节律限额配置。
final limitConfigProvider = FutureProvider<RhythmPlanModel>((ref) async {
  return ref.watch(settingsServiceProvider).loadLimitConfig();
});

/// 当前节律计划（可能为空）。
final planProvider = FutureProvider<PlanModel?>((ref) async {
  return ref.watch(settingsServiceProvider).loadPlan();
});

/// 静心图库随机图片 API 基础地址。
final randomImageApiUrlProvider = FutureProvider<String>((ref) async {
  return ref.watch(settingsServiceProvider).loadRandomImageApiUrl();
});

/// 静心图库默认目录筛选（空字符串表示全部）。
final randomImageDirProvider = FutureProvider<String>((ref) async {
  return ref.watch(settingsServiceProvider).loadRandomImageDir();
});

/// 匿名用户标识（首次访问自动生成）。
final userIdProvider = FutureProvider<String>((ref) async {
  return ref.watch(settingsServiceProvider).loadUserId();
});

/// 用户昵称。
final nicknameProvider = FutureProvider<String>((ref) async {
  return ref.watch(settingsServiceProvider).loadNickname();
});

/// 本地头像路径（空字符串表示未设置）。
final avatarPathProvider = FutureProvider<String>((ref) async {
  return ref.watch(settingsServiceProvider).loadAvatarPath();
});

/// 是否参与公开排行榜。
final optInLeaderboardProvider = FutureProvider<bool>((ref) async {
  return ref.watch(settingsServiceProvider).loadOptInLeaderboard();
});

/// 保存字段配置并刷新。
Future<void> saveFieldConfigs(WidgetRef ref, List<FieldConfigModel> configs) async {
  await ref.read(settingsServiceProvider).saveFieldConfigs(configs);
  ref.invalidate(fieldConfigsProvider);
}

/// 保存限额配置并刷新。
Future<void> saveLimitConfig(WidgetRef ref, RhythmPlanModel config) async {
  await ref.read(settingsServiceProvider).saveLimitConfig(config);
  ref.invalidate(limitConfigProvider);
}

/// 保存计划并刷新。
Future<void> savePlan(WidgetRef ref, PlanModel plan) async {
  await ref.read(settingsServiceProvider).savePlan(plan);
  ref.invalidate(planProvider);
}

/// 删除计划并刷新。
Future<void> deletePlan(WidgetRef ref) async {
  await ref.read(settingsServiceProvider).deletePlan();
  ref.invalidate(planProvider);
}

/// 保存静心图库接口配置并刷新。
Future<void> saveRandomImageSettings(
  WidgetRef ref, {
  required String apiUrl,
  required String dir,
}) async {
  await ref.read(settingsServiceProvider).saveRandomImageApiUrl(apiUrl);
  await ref.read(settingsServiceProvider).saveRandomImageDir(dir);
  ref.invalidate(randomImageApiUrlProvider);
  ref.invalidate(randomImageDirProvider);
}

/// 保存昵称并刷新，随后后台静默同步到云端。
Future<void> saveNickname(WidgetRef ref, String nickname) async {
  await ref.read(settingsServiceProvider).saveNickname(nickname);
  ref.invalidate(nicknameProvider);
  LeaderboardService.syncFromLocal();
}

/// 保存头像路径并刷新。
Future<void> saveAvatarPath(WidgetRef ref, String path) async {
  await ref.read(settingsServiceProvider).saveAvatarPath(path);
  ref.invalidate(avatarPathProvider);
}

/// 保存排行榜参与状态并刷新，随后后台静默同步到云端。
Future<void> saveOptInLeaderboard(WidgetRef ref, bool value) async {
  await ref.read(settingsServiceProvider).saveOptInLeaderboard(value);
  ref.invalidate(optInLeaderboardProvider);
  LeaderboardService.syncFromLocal();
}

/// 超限失败检查（严格 / 温和模式）：
/// - 今天次数超过每日限额（若已设置）时失败；
/// - 计划时段内总次数超过总限额（温和模式另加超限次数）时失败。
/// 标记计划失败，返回是否失败。
Future<bool> checkPlanFailure(WidgetRef ref) async {
  final plan = await ref.read(planProvider.future);
  if (plan == null || plan.failed || plan.succeeded) {
    return false;
  }
  final mode = plan.mode;
  if (mode != '严格' && mode != '温和') {
    return false;
  }
  final db = ref.read(databaseProvider);
  final now = DateTime.now();
  final day = DateTime(now.year, now.month, now.day);
  final todayEnd = day.add(const Duration(days: 1));

  if (plan.limit > 0) {
    final records = await db.getRecordsBetween(day, todayEnd);
    var total = 0;
    for (final r in records) {
      total += r.count;
    }
    if (total > plan.limit) {
      await savePlan(ref, plan.copyWith(failed: true));
      return true;
    }
  }

  if (plan.totalLimit > 0) {
    final start = plan.startDate;
    final periodRecords = await db.getRecordsBetween(start, todayEnd);
    var periodTotal = 0;
    for (final r in periodRecords) {
      periodTotal += r.count;
    }
    final threshold =
        plan.totalLimit + (mode == '温和' ? plan.allowance : 0);
    if (periodTotal > threshold) {
      await savePlan(ref, plan.copyWith(failed: true));
      return true;
    }
  }
  return false;
}

/// 计划成功检查：计划周期结束且未失败时标记成功，返回成功后的计划，否则返回 null。
Future<PlanModel?> checkPlanSuccess(WidgetRef ref) async {
  final plan = await ref.read(planProvider.future);
  if (plan == null || plan.failed || plan.succeeded) {
    return null;
  }
  final now = DateTime.now();
  if (!plan.isActive(now)) {
    final succeeded = plan.copyWith(succeeded: true);
    await savePlan(ref, succeeded);
    return succeeded;
  }
  return null;
}
