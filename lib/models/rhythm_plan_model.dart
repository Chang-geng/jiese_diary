/// 节律限额配置模型：统计对象、统计周期与次数上限。
class RhythmPlanModel {
  /// 唯一标识。
  final String id;

  /// 统计对象（如“视频”“游戏”）。
  final String name;

  /// 统计周期：每天 / 每周 / 每月。
  final String period;

  /// 次数上限。
  final int limit;

  /// 是否启用。
  final bool enabled;

  /// 排序权重，数值越小越靠前。
  final int sortOrder;

  const RhythmPlanModel({
    required this.id,
    required this.name,
    this.period = '每天',
    this.limit = 10,
    this.enabled = true,
    this.sortOrder = 0,
  });

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'period': period,
      'limit': limit,
      'enabled': enabled,
      'sortOrder': sortOrder,
    };
  }

  factory RhythmPlanModel.fromMap(Map<String, dynamic> map) {
    return RhythmPlanModel(
      id: map['id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      period: map['period'] as String? ?? '每天',
      limit: map['limit'] as int? ?? 10,
      enabled: map['enabled'] as bool? ?? true,
      sortOrder: map['sortOrder'] as int? ?? 0,
    );
  }

  RhythmPlanModel copyWith({
    String? id,
    String? name,
    String? period,
    int? limit,
    bool? enabled,
    int? sortOrder,
  }) {
    return RhythmPlanModel(
      id: id ?? this.id,
      name: name ?? this.name,
      period: period ?? this.period,
      limit: limit ?? this.limit,
      enabled: enabled ?? this.enabled,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }
}
