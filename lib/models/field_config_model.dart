/// 自定义字段配置模型：记录页中可动态开关、排序的扩展字段。
class FieldConfigModel {
  /// 字段唯一标识，例如 `comfort_score`、`url`、`emotion`。
  final String key;

  /// 展示名称。
  final String label;

  /// 是否启用（开关状态）。
  final bool enabled;

  /// 排序权重，数值越小越靠前。
  final int sortOrder;

  const FieldConfigModel({
    required this.key,
    required this.label,
    this.enabled = false,
    this.sortOrder = 0,
  });

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'key': key,
      'label': label,
      'enabled': enabled,
      'sortOrder': sortOrder,
    };
  }

  factory FieldConfigModel.fromMap(Map<String, dynamic> map) {
    return FieldConfigModel(
      key: map['key'] as String? ?? '',
      label: map['label'] as String? ?? '',
      enabled: map['enabled'] as bool? ?? false,
      sortOrder: map['sortOrder'] as int? ?? 0,
    );
  }

  FieldConfigModel copyWith({
    String? key,
    String? label,
    bool? enabled,
    int? sortOrder,
  }) {
    return FieldConfigModel(
      key: key ?? this.key,
      label: label ?? this.label,
      enabled: enabled ?? this.enabled,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }
}
