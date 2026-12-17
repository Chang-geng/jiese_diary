import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/field_config_model.dart';
import '../../providers/record_providers.dart';
import '../../providers/settings_providers.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';

/// 记录字段管理页：通过 Switch 控制字段在记录页的显示与隐藏。
class FieldManagementScreen extends ConsumerStatefulWidget {
  const FieldManagementScreen({super.key});

  @override
  ConsumerState<FieldManagementScreen> createState() => _FieldManagementScreenState();
}

class _FieldManagementScreenState extends ConsumerState<FieldManagementScreen> {
  List<FieldConfigModel> _configs = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final configs = await ref.read(settingsServiceProvider).loadFieldConfigs();
    if (mounted) {
      setState(() => _configs = configs);
    }
  }

  Future<void> _toggle(int index, bool value) async {
    final updated = List<FieldConfigModel>.of(_configs);
    updated[index] = updated[index].copyWith(enabled: value);
    setState(() => _configs = updated);
    await saveFieldConfigs(ref, updated);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('记录字段')),
      body: ListView(
        padding: const EdgeInsets.all(AppDimens.pagePadding),
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: AppDimens.spacingMd),
            child: Text('控制以下字段在记录页的显示与隐藏', style: AppTextStyles.bodySecondary),
          ),
          ...List.generate(_configs.length, (i) {
            final c = _configs[i];
            return Card(
              color: AppColors.card,
              elevation: 0,
              margin: const EdgeInsets.only(bottom: AppDimens.spacingSm),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimens.radiusCard),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimens.cardPadding,
                  vertical: AppDimens.spacingXs,
                ),
                child: Row(
                  children: [
                    Expanded(child: Text(c.label, style: AppTextStyles.body)),
                    Switch(value: c.enabled, onChanged: (v) => _toggle(i, v)),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
