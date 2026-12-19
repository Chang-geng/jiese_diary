import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../models/leaderboard_entry.dart';
import '../models/title_badge_model.dart';
import 'database_helper.dart';
import 'settings_service.dart';
import 'stats_calculator.dart';

/// 云端排行榜与数据同步服务。
///
/// 后端接口：
/// - `POST /api/sync`：上传当前用户信息与天数；
/// - `GET /api/leaderboard?type=discipline|impulse&userId=xxx`：拉取榜单。
class LeaderboardService {
  LeaderboardService._();

  static final LeaderboardService instance = LeaderboardService._();

  /// 从本地读取当前用户信息与天数，静默同步到云端，返回是否成功。
  static Future<bool> syncFromLocal() async {
    try {
      final settings = SettingsService.instance;
      final userId = await settings.loadUserId();
      final nickname = await settings.loadNickname();
      final optIn = await settings.loadOptInLeaderboard();
      final records = await DatabaseHelper.instance.getAllRecords();
      final startDate = await settings.loadStartDate();
      final disciplineDays = computeStreakDays(records, startDate: startDate);
      final impulseDays = computeFlyStreakDays(records);
      final title = TitleBadgeModel.badgeFor(disciplineDays).title;
      await instance.sync(
        userId: userId,
        nickname: nickname,
        title: title,
        optInLeaderboard: optIn,
        disciplineDays: disciplineDays,
        impulseDays: impulseDays,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// 上传当前用户信息到云端。
  Future<void> sync({
    required String userId,
    required String nickname,
    required String title,
    required bool optInLeaderboard,
    required int disciplineDays,
    required int impulseDays,
  }) async {
    final uri = Uri.parse('${await _base()}/api/sync');
    final resp = await http
        .post(
          uri,
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode(<String, dynamic>{
            'userId': userId,
            'nickname': nickname,
            'title': title,
            'optInLeaderboard': optInLeaderboard,
            'disciplineDays': disciplineDays,
            'impulseDays': impulseDays,
          }),
        )
        .timeout(const Duration(seconds: 8));
    if (resp.statusCode != 200) {
      throw Exception('sync failed: HTTP ${resp.statusCode}');
    }
  }

  /// 拉取榜单。
  ///
  /// [type]：`discipline`（自律榜）或 `impulse`（魔丸榜）。
  Future<List<LeaderboardEntry>> fetchLeaderboard({
    required String type,
    required String userId,
  }) async {
    final uri = Uri.parse('${await _base()}/api/leaderboard').replace(
      queryParameters: <String, String>{'type': type, 'userId': userId},
    );
    final resp = await http.get(uri).timeout(const Duration(seconds: 8));
    if (resp.statusCode != 200) {
      throw Exception('fetch failed: HTTP ${resp.statusCode}');
    }
    final decoded = jsonDecode(resp.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('bad response');
    }
    final list = decoded['list'];
    if (list is! List) {
      throw Exception('bad list');
    }
    return list.map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      final days = (m['days'] as num?)?.toInt() ?? 0;
      final String badgeTitle;
      final Color badgeColor;
      if (type == 'discipline') {
        final b = TitleBadgeModel.badgeFor(days);
        badgeTitle = b.title;
        badgeColor = b.color;
      } else {
        final b = DevilBadgeModel.badgeFor(days);
        badgeTitle = b.title;
        badgeColor = b.color;
      }
      return LeaderboardEntry(
        rank: (m['rank'] as num?)?.toInt() ?? 0,
        nickname: m['nickname'] as String? ?? '',
        title: m['title'] as String? ?? badgeTitle,
        color: badgeColor,
        days: days,
        isMe: m['isMe'] as bool? ?? false,
      );
    }).toList();
  }

  Future<String> _base() async {
    var base = await SettingsService.instance.loadRandomImageApiUrl();
    if (base.endsWith('/')) {
      base = base.substring(0, base.length - 1);
    }
    return base;
  }
}
