import 'dart:convert';

/// 记录核心模型。
///
/// `records` 表仅保留核心固定列：
/// `id`, `timestamp`, `count`, `duration_minutes`, `comfort_score`, `note`；
/// 其余动态字段统一序列化进 `extraFields`（对应表的 `extra_fields_json` 列）。
class RecordModel {
  final int? id;

  /// 记录发生时间。
  final DateTime timestamp;

  /// 次数。
  final int count;

  /// 持续时间（分钟）。
  final int durationMinutes;

  /// 舒适度评分。
  final int comfortScore;

  /// 备注。
  final String note;

  /// 动态扩展字段（如 url、image、props、location、emotion 等）。
  final Map<String, dynamic> extraFields;

  const RecordModel({
    this.id,
    required this.timestamp,
    this.count = 1,
    this.durationMinutes = 0,
    this.comfortScore = 0,
    this.note = '',
    this.extraFields = const {},
  });

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      if (id != null) 'id': id,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'count': count,
      'duration_minutes': durationMinutes,
      'comfort_score': comfortScore,
      'note': note,
      'extra_fields_json': jsonEncode(extraFields),
    };
  }

  factory RecordModel.fromMap(Map<String, dynamic> map) {
    return RecordModel(
      id: map['id'] as int?,
      timestamp:
          DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int? ?? 0),
      count: map['count'] as int? ?? 1,
      durationMinutes: map['duration_minutes'] as int? ?? 0,
      comfortScore: map['comfort_score'] as int? ?? 0,
      note: map['note'] as String? ?? '',
      extraFields: _decodeExtraFields(map['extra_fields_json'] as String?),
    );
  }

  RecordModel copyWith({
    int? id,
    DateTime? timestamp,
    int? count,
    int? durationMinutes,
    int? comfortScore,
    String? note,
    Map<String, dynamic>? extraFields,
  }) {
    return RecordModel(
      id: id ?? this.id,
      timestamp: timestamp ?? this.timestamp,
      count: count ?? this.count,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      comfortScore: comfortScore ?? this.comfortScore,
      note: note ?? this.note,
      extraFields: extraFields ?? this.extraFields,
    );
  }

  static Map<String, dynamic> _decodeExtraFields(String? raw) {
    if (raw == null || raw.isEmpty) {
      return <String, dynamic>{};
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      return <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }
}
