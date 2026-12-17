import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/field_config_model.dart';
import '../models/plan_model.dart';
import '../models/record_model.dart';
import '../models/rhythm_plan_model.dart';
import 'database_helper.dart';

/// 设置服务：管理自定义字段开关/排序与节律限额配置（shared_preferences），
/// 并提供一键生成测试记录的调试方法。
class SettingsService {
  SettingsService._();

  static final SettingsService instance = SettingsService._();

  static const String _keyFieldConfigs = 'field_configs';
  static const String _keyLimitConfig = 'rhythm_limit_config';
  static const String _keyPlan = 'rhythm_plan';
  static const String _keyRandomImageApiUrl = 'random_image_api_url';
  static const String _keyRandomImageDir = 'random_image_dir';
  static const String _keyUserId = 'user_id';
  static const String _keyNickname = 'nickname';
  static const String _keyAvatarPath = 'avatar_path';
  static const String _keyOptInLeaderboard = 'opt_in_leaderboard';

  /// 静心图库随机图片 API 默认基础地址。
  static const String defaultRandomImageApiUrl =
      'https://api.lolicona.eu.org';

  /// 静心图库默认目录筛选（空字符串表示全部分类）。
  static const String defaultRandomImageDir = '';

  /// 默认字段配置（截图涉及的动态扩展字段）。
  static const List<FieldConfigModel> defaultFieldConfigs = [
    FieldConfigModel(key: 'comfort_score', label: '舒适度', enabled: true, sortOrder: 0),
    FieldConfigModel(key: 'duration_minutes', label: '持续时间', enabled: true, sortOrder: 1),
    FieldConfigModel(key: 'note', label: '备注', enabled: true, sortOrder: 2),
    FieldConfigModel(key: 'url', label: 'URL', enabled: false, sortOrder: 3),
    FieldConfigModel(key: 'image', label: '图片', enabled: false, sortOrder: 4),
    FieldConfigModel(key: 'props', label: '道具', enabled: false, sortOrder: 5),
    FieldConfigModel(key: 'location', label: '地点', enabled: false, sortOrder: 6),
    FieldConfigModel(key: 'emotion', label: '欲望强度', enabled: false, sortOrder: 7),
  ];

  static const List<String> _mockNotes = [
    '状态不错',
    '稍微有点累',
    '正常记录',
    '感觉良好',
    '需要休息',
  ];

  static const List<String> _mockLocations = ['家里', '办公室', '户外', '健身房'];

  static const List<String> _mockEmotions = ['轻微', '中等', '强烈', '极强'];

  // ---- 字段开关配置 ----

  Future<List<FieldConfigModel>> loadFieldConfigs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyFieldConfigs);
    List<FieldConfigModel> configs;
    if (raw == null || raw.isEmpty) {
      configs = List<FieldConfigModel>.of(defaultFieldConfigs);
    } else {
      final decoded = _decodeList(raw);
      configs = decoded == null
          ? List<FieldConfigModel>.of(defaultFieldConfigs)
          : decoded
              .map((e) => FieldConfigModel.fromMap(Map<String, dynamic>.from(e)))
              .toList();
    }
    // 历史数据迁移：情绪 → 欲望强度。
    var changed = false;
    final migrated = configs.map((c) {
      if (c.key == 'emotion' && c.label == '情绪') {
        changed = true;
        return c.copyWith(label: '欲望强度');
      }
      return c;
    }).toList();
    if (changed) {
      await saveFieldConfigs(migrated);
    }
    return migrated;
  }

  Future<void> saveFieldConfigs(List<FieldConfigModel> configs) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keyFieldConfigs,
      jsonEncode(configs.map((c) => c.toMap()).toList()),
    );
  }

  // ---- 节律限额配置 ----

  Future<RhythmPlanModel> loadLimitConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyLimitConfig);
    if (raw == null || raw.isEmpty) {
      return const RhythmPlanModel(id: 'default', name: '视频', period: '每天', limit: 10);
    }
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return RhythmPlanModel.fromMap(map);
    } catch (_) {
      return const RhythmPlanModel(id: 'default', name: '视频', period: '每天', limit: 10);
    }
  }

  Future<void> saveLimitConfig(RhythmPlanModel config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLimitConfig, jsonEncode(config.toMap()));
  }

  // ---- 节律计划 ----

  Future<PlanModel?> loadPlan() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyPlan);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      return PlanModel.fromMap(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> savePlan(PlanModel plan) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyPlan, jsonEncode(plan.toMap()));
  }

  Future<void> deletePlan() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyPlan);
  }

  // ---- 静心图库接口 ----

  Future<String> loadRandomImageApiUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyRandomImageApiUrl) ?? defaultRandomImageApiUrl;
  }

  Future<void> saveRandomImageApiUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyRandomImageApiUrl, url);
  }

  Future<String> loadRandomImageDir() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyRandomImageDir) ?? defaultRandomImageDir;
  }

  Future<void> saveRandomImageDir(String dir) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyRandomImageDir, dir);
  }

  // ---- 个人资料 ----

  /// 读取匿名用户标识，首次访问时自动生成并持久化。
  Future<String> loadUserId() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(_keyUserId);
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }
    final id = const Uuid().v4();
    await prefs.setString(_keyUserId, id);
    return id;
  }

  /// 读取昵称，未设置时返回随机代号（如「行者#4821」）。
  Future<String> loadNickname() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyNickname) ?? _generateNickname();
  }

  Future<void> saveNickname(String nickname) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyNickname, nickname);
  }

  /// 读取本地头像路径（空字符串表示未设置）。
  Future<String> loadAvatarPath() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyAvatarPath) ?? '';
  }

  Future<void> saveAvatarPath(String path) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyAvatarPath, path);
  }

  /// 是否参与公开排行榜（默认 false）。
  Future<bool> loadOptInLeaderboard() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyOptInLeaderboard) ?? false;
  }

  Future<void> saveOptInLeaderboard(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyOptInLeaderboard, value);
  }

  String _generateNickname() {
    final n = 1000 + Random().nextInt(9000);
    return '行者#$n';
  }

  // ---- 测试数据 ----

  /// 一键生成最近 30 天的逼真测试记录（会先清空现有记录）。
  /// 返回插入的记录条数。
  Future<int> generateMockRecords() async {
    final helper = DatabaseHelper.instance;
    await helper.clearAllRecords();

    final random = Random(42);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var inserted = 0;

    for (var i = 29; i >= 0; i--) {
      final day = today.subtract(Duration(days: i));
      // 约 1/4 的日期留空，让热力图更真实。
      if (random.nextInt(4) == 0) {
        continue;
      }
      final record = RecordModel(
        timestamp: day.add(
          Duration(hours: 8 + random.nextInt(12), minutes: random.nextInt(60)),
        ),
        count: 1 + random.nextInt(3),
        durationMinutes: 10 + random.nextInt(50),
        comfortScore: 1 + random.nextInt(5),
        note: _mockNotes[random.nextInt(_mockNotes.length)],
        extraFields: <String, dynamic>{
          if (random.nextBool())
            'location': _mockLocations[random.nextInt(_mockLocations.length)],
          if (random.nextBool())
            'emotion': _mockEmotions[random.nextInt(_mockEmotions.length)],
        },
      );
      await helper.insertRecord(record);
      inserted++;
    }
    return inserted;
  }

  List<dynamic>? _decodeList(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded;
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
