import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/rhythm_plan_model.dart';
import '../../providers/record_providers.dart';
import '../../providers/settings_providers.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/step_counter.dart';

const List<String> _kPeriods = ['每天', '每周', '每月'];

/// 节律限额设置页：统计周期与次数上限。
class LimitSettingsScreen extends ConsumerStatefulWidget {
  const LimitSettingsScreen({super.key});

  @override
  ConsumerState<LimitSettingsScreen> createState() => _LimitSettingsScreenState();
}

class _LimitSettingsScreenState extends ConsumerState<LimitSettingsScreen> {
  String _period = '每天';
  int _limit = 10;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final config = await ref.read(settingsServiceProvider).loadLimitConfig();
    if (mounted) {
      setState(() {
        _period = config.period;
        _limit = config.limit;
      });
    }
  }

  Future<void> _save() async {
    await saveLimitConfig(
      ref,
      RhythmPlanModel(id: 'default', name: '', period: _period, limit: _limit),
    );
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('限额设置')),
      body: ListView(
        padding: const EdgeInsets.all(AppDimens.pagePadding),
        children: [
          _fieldLabel('统计周期'),
          _chipRow(_kPeriods, _period, (v) => setState(() => _period = v)),
          const SizedBox(height: AppDimens.spacingLg),
          _fieldLabel('次数上限'),
          _limitCard(),
          const SizedBox(height: AppDimens.spacingLg),
          SizedBox(
            width: double.infinity,
            child: FilledButton(onPressed: _save, child: const Text('保存')),
          ),
        ],
      ),
    );
  }

  Widget _limitCard() {
    return Card(
      color: AppColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppDimens.spacingMd),
        child: Center(
          child: StepCounter(
            value: _limit,
            min: 1,
            max: 99,
            onChanged: (v) => setState(() => _limit = v),
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimens.spacingSm),
      child: Text(text, style: AppTextStyles.bodySecondary),
    );
  }

  Widget _chipRow(
    List<String> options,
    String selected,
    ValueChanged<String> onSelect,
  ) {
    return Wrap(
      spacing: AppDimens.spacingSm,
      runSpacing: AppDimens.spacingSm,
      children: options.map((o) {
        final isSelected = o == selected;
        return ChoiceChip(
          label: Text(o),
          selected: isSelected,
          onSelected: (_) => onSelect(o),
          selectedColor: AppColors.primary,
          labelStyle: AppTextStyles.chipLabel.copyWith(
            color: isSelected ? Colors.white : AppColors.textPrimary,
          ),
          backgroundColor: AppColors.card,
          side: BorderSide(color: isSelected ? AppColors.primary : AppColors.divider),
          showCheckmark: false,
        );
      }).toList(),
    );
  }
}
