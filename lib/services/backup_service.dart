import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/field_config_model.dart';
import '../models/plan_model.dart';
import '../models/record_model.dart';
import '../models/rhythm_plan_model.dart';
import 'database_helper.dart';
import 'settings_service.dart';

/// 备份数据（解析结果）。
class BackupData {
  final DateTime? exportedAt;
  final List<RecordModel> records;
  final Map<String, dynamic> settings;

  const BackupData({
    required this.exportedAt,
    required this.records,
    required this.settings,
  });
}

/// 本地数据备份与恢复服务。
class BackupService {
  BackupService._();

  static final BackupService instance = BackupService._();

  final DatabaseHelper _db = DatabaseHelper.instance;
  final SettingsService _settings = SettingsService.instance;

  /// 导出备份：组装 JSON、写入临时目录并弹出系统分享面板。
  Future<void> exportBackup() async {
    final records = await _db.getAllRecords();
    final fieldConfigs = await _settings.loadFieldConfigs();
    final limitConfig = await _settings.loadLimitConfig();
    final plan = await _settings.loadPlan();

    final now = DateTime.now();
    final data = <String, dynamic>{
      'app': 'rhythm_app',
      'version': 1,
      'exported_at': now.toIso8601String(),
      'settings': <String, dynamic>{
        'field_configs': fieldConfigs.map((c) => c.toMap()).toList(),
        'limit_config': limitConfig.toMap(),
        'plan': plan?.toMap(),
      },
      'records': records.map((r) {
        final m = r.toMap();
        m.remove('id');
        return m;
      }).toList(),
    };

    final dir = await getTemporaryDirectory();
    final fileName = 'rhythm_backup_${_timestamp(now)}.json';
    final file = File(p.join(dir.path, fileName));
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(data));

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: '节奏记录备份',
      ),
    );
  }

  /// 选择备份文件并解析校验，返回备份数据；用户取消时返回 null。
  Future<BackupData?> pickBackup() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (files.isEmpty) {
      return null;
    }
    final path = files.single.path;
    if (path == null) {
      throw Exception('无法读取所选文件，请重新选择');
    }
    final content = await File(path).readAsString();
    return _parseBackup(content);
  }

  /// 执行恢复，返回写入的记录条数。
  Future<int> restoreBackup(BackupData data, {required bool merge}) async {
    final int written;
    if (merge) {
      final existing = await _db.getAllRecords();
      final keys = existing.map(_dedupKey).toSet();
      final toInsert =
          data.records.where((r) => !keys.contains(_dedupKey(r))).toList();
      await _db.insertAllRecords(toInsert);
      written = toInsert.length;
    } else {
      await _db.replaceAllRecords(data.records);
      written = data.records.length;
    }
    await _restoreSettings(data.settings);
    return written;
  }

  BackupData _parseBackup(String content) {
    final dynamic decoded;
    try {
      decoded = jsonDecode(content);
    } catch (_) {
      throw Exception('备份文件不是有效的 JSON 格式');
    }
    if (decoded is! Map<String, dynamic>) {
      throw Exception('备份文件格式不正确');
    }
    final app = decoded['app'];
    if (app is String && app != 'rhythm_app') {
      throw Exception('这不是本应用（rhythm_app）的备份文件');
    }
    final recordsRaw = decoded['records'];
    if (recordsRaw is! List) {
      throw Exception('备份文件中缺少有效的 records 记录数组');
    }
    final records = recordsRaw
        .whereType<Map>()
        .map((e) => RecordModel.fromMap(Map<String, dynamic>.from(e)))
        .toList();

    final settingsRaw = decoded['settings'];
    final settings =
        settingsRaw is Map<String, dynamic> ? settingsRaw : const <String, dynamic>{};

    final exportedAtRaw = decoded['exported_at'];
    DateTime? exportedAt;
    if (exportedAtRaw is String) {
      exportedAt = DateTime.tryParse(exportedAtRaw);
    }

    return BackupData(exportedAt: exportedAt, records: records, settings: settings);
  }

  Future<void> _restoreSettings(Map<String, dynamic> settings) async {
    final fieldConfigsRaw = settings['field_configs'];
    if (fieldConfigsRaw is List) {
      final configs = fieldConfigsRaw
          .whereType<Map>()
          .map((e) => FieldConfigModel.fromMap(Map<String, dynamic>.from(e)))
          .toList();
      if (configs.isNotEmpty) {
        await _settings.saveFieldConfigs(configs);
      }
    }
    final limitRaw = settings['limit_config'];
    if (limitRaw is Map) {
      await _settings.saveLimitConfig(
        RhythmPlanModel.fromMap(Map<String, dynamic>.from(limitRaw)),
      );
    }
    final planRaw = settings['plan'];
    if (planRaw is Map) {
      await _settings.savePlan(
        PlanModel.fromMap(Map<String, dynamic>.from(planRaw)),
      );
    }
  }

  String _dedupKey(RecordModel r) =>
      '${r.timestamp.millisecondsSinceEpoch}|${r.note}|${r.count}';

  String _timestamp(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}${two(d.month)}${two(d.day)}_${two(d.hour)}${two(d.minute)}';
  }
}
