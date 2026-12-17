/// 节律计划模型：计划模式 + 目标天数 + 每日限额 + 计划总限额 + 超限次数 + 开始日期。
class PlanModel {
  /// 唯一标识。
  final String id;

  /// 计划模式：温和 / 严格 / 开放。
  final String mode;

  /// 目标天数。
  final int targetDays;

  /// 每日限额（次数），0 表示不限。
  final int limit;

  /// 计划时段内的总限额（次数），0 表示不限。
  final int totalLimit;

  /// 温和模式允许超出总限额的次数（仅温和模式生效）。
  final int allowance;

  /// 计划开始时间（创建时刻，精确到时分秒）。
  final DateTime startDate;

  /// 是否已失败（超限）。
  final bool failed;

  /// 是否已成功（完成目标天数且未失败）。
  final bool succeeded;

  const PlanModel({
    required this.id,
    required this.mode,
    required this.targetDays,
    required this.startDate,
    this.limit = 0,
    this.totalLimit = 0,
    this.allowance = 0,
    this.failed = false,
    this.succeeded = false,
  });

  /// 已进行天数（从开始日期到今天的整天数 + 1）。
  int elapsedDays(DateTime now) {
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(start).inDays + 1;
    return diff < 1 ? 1 : diff;
  }

  /// 是否仍在计划周期内。
  bool isActive(DateTime now) => elapsedDays(now) <= targetDays;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'mode': mode,
      'targetDays': targetDays,
      'limit': limit,
      'totalLimit': totalLimit,
      'allowance': allowance,
      'startDate': startDate.millisecondsSinceEpoch,
      'failed': failed,
      'succeeded': succeeded,
    };
  }

  factory PlanModel.fromMap(Map<String, dynamic> map) {
    return PlanModel(
      id: map['id'] as String? ?? '',
      mode: map['mode'] as String? ?? '温和',
      targetDays: map['targetDays'] as int? ?? 21,
      limit: map['limit'] as int? ?? 0,
      totalLimit: map['totalLimit'] as int? ?? 0,
      allowance: map['allowance'] as int? ?? 0,
      startDate: DateTime.fromMillisecondsSinceEpoch(
          map['startDate'] as int? ?? DateTime.now().millisecondsSinceEpoch),
      failed: map['failed'] as bool? ?? false,
      succeeded: map['succeeded'] as bool? ?? false,
    );
  }

  PlanModel copyWith({
    String? id,
    String? mode,
    int? targetDays,
    int? limit,
    int? totalLimit,
    int? allowance,
    DateTime? startDate,
    bool? failed,
    bool? succeeded,
  }) {
    return PlanModel(
      id: id ?? this.id,
      mode: mode ?? this.mode,
      targetDays: targetDays ?? this.targetDays,
      limit: limit ?? this.limit,
      totalLimit: totalLimit ?? this.totalLimit,
      allowance: allowance ?? this.allowance,
      startDate: startDate ?? this.startDate,
      failed: failed ?? this.failed,
      succeeded: succeeded ?? this.succeeded,
    );
  }
}
