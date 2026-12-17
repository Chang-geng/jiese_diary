import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/plan_model.dart';
import '../../providers/settings_providers.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/step_counter.dart';

class _ModeItem {
  final String key;
  final String title;
  final String description;
  const _ModeItem(this.key, this.title, this.description);
}

const List<_ModeItem> _kModes = [
  _ModeItem('温和', '温和模式', '允许超限若干次，超限过多即失败'),
  _ModeItem('严格', '严格模式', '严格执行限额，超限即计划失败'),
  _ModeItem('开放', '开放模式', '不限次数，自由记录'),
];

/// 创建 / 修改计划页面：第一步选模式，第二步设目标天数，第三步设限额（每日 + 总限额）。
class CreatePlanScreen extends ConsumerStatefulWidget {
  /// 传入表示编辑已有计划，否则为新建。
  final PlanModel? initial;

  const CreatePlanScreen({super.key, this.initial});

  @override
  ConsumerState<CreatePlanScreen> createState() => _CreatePlanScreenState();
}

class _CreatePlanScreenState extends ConsumerState<CreatePlanScreen> {
  int _step = 0;
  late String _mode;
  late int _targetDays;
  late int _limit;
  late int _totalLimit;
  late int _allowance;
  late final TextEditingController _targetDaysController;
  late final TextEditingController _dailyLimitController;
  late final TextEditingController _totalLimitController;
  late final TextEditingController _allowanceController;

  bool get _isEditing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final p = widget.initial;
    _mode = p?.mode ?? '温和';
    _targetDays = p?.targetDays ?? 21;
    _limit = p?.limit ?? 0;
    _totalLimit = p?.totalLimit ?? 0;
    _allowance = p?.allowance ?? 0;
    _targetDaysController = TextEditingController(text: '$_targetDays');
    _dailyLimitController =
        TextEditingController(text: _limit == 0 ? '' : '$_limit');
    _totalLimitController =
        TextEditingController(text: _totalLimit == 0 ? '' : '$_totalLimit');
    _allowanceController =
        TextEditingController(text: _allowance == 0 ? '' : '$_allowance');
  }

  @override
  void dispose() {
    _targetDaysController.dispose();
    _dailyLimitController.dispose();
    _totalLimitController.dispose();
    _allowanceController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_mode != '开放' && _totalLimit <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请填写计划总限额')),
      );
      return;
    }
    final now = DateTime.now();
    final plan = PlanModel(
      id: widget.initial?.id ?? 'default',
      mode: _mode,
      targetDays: _targetDays,
      limit: _limit,
      totalLimit: _totalLimit,
      allowance: _mode == '温和' ? _allowance : 0,
      startDate: widget.initial?.startDate ?? now,
      failed: false,
      succeeded: false,
    );
    await savePlan(ref, plan);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['选择计划模式', '设置目标天数', '设置限额'];
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? '修改计划' : '创建计划')),
      body: ListView(
        padding: const EdgeInsets.all(AppDimens.pagePadding),
        children: [
          Text(titles[_step], style: AppTextStyles.sectionTitle),
          const SizedBox(height: AppDimens.spacingLg),
          if (_step == 0)
            ..._kModes.map(_modeCard)
          else if (_step == 1) ...[
            _fieldLabel('目标天数'),
            _stepCard(
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  StepCounter(
                    value: _targetDays,
                    min: 1,
                    max: 365,
                    onChanged: (v) {
                      setState(() => _targetDays = v);
                      _targetDaysController.text = '$v';
                    },
                  ),
                  const SizedBox(height: AppDimens.spacingMd),
                  _numberField(
                    controller: _targetDaysController,
                    suffix: '天',
                    hint: '手动输入天数',
                    onChanged: (v) {
                      final n = int.tryParse(v.trim());
                      if (n != null && n >= 1 && n <= 365) {
                        setState(() => _targetDays = n);
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimens.spacingMd),
            Text('计划将持续 $_targetDays 天', style: AppTextStyles.bodySecondary),
          ] else if (_mode == '开放') ...[
            _stepCard(
              const Text('开放模式不限次数，无需设置限额', style: AppTextStyles.bodySecondary),
            ),
          ] else ...[
            _fieldLabel('每日限额（次，选填）'),
            _stepCard(
              _numberField(
                controller: _dailyLimitController,
                suffix: '次',
                hint: '留空表示不限',
                onChanged: (v) =>
                    setState(() => _limit = int.tryParse(v.trim()) ?? 0),
              ),
            ),
            const SizedBox(height: AppDimens.spacingMd),
            Text(
              _limit <= 0 ? '不限制每日次数' : '每天最多记录 $_limit 次',
              style: AppTextStyles.bodySecondary,
            ),
            const SizedBox(height: AppDimens.spacingLg),
            _fieldLabel('计划总限额（次，必填）'),
            _stepCard(
              _numberField(
                controller: _totalLimitController,
                suffix: '次',
                hint: '请输入计划总限额',
                onChanged: (v) =>
                    setState(() => _totalLimit = int.tryParse(v.trim()) ?? 0),
              ),
            ),
            const SizedBox(height: AppDimens.spacingMd),
            Text(
              _totalLimit <= 0 ? '请填写计划总限额' : '计划时段内最多记录 $_totalLimit 次',
              style: AppTextStyles.bodySecondary,
            ),
            if (_mode == '温和') ...[
              const SizedBox(height: AppDimens.spacingLg),
              _fieldLabel('超限次数'),
              _stepCard(
                _numberField(
                  controller: _allowanceController,
                  suffix: '次',
                  hint: '允许超出总限额的次数',
                  onChanged: (v) =>
                      setState(() => _allowance = int.tryParse(v.trim()) ?? 0),
                ),
              ),
              const SizedBox(height: AppDimens.spacingMd),
              Text(
                _totalLimit <= 0
                    ? '超限次数需配合计划总限额使用'
                    : '总次数超过 ${_totalLimit + _allowance} 次才失败',
                style: AppTextStyles.bodySecondary,
              ),
            ],
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppDimens.cardPadding),
          child: Row(
            children: [
              if (_step > 0) ...[
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() => _step -= 1),
                    child: const Text('上一步'),
                  ),
                ),
                const SizedBox(width: AppDimens.spacingMd),
              ],
              Expanded(
                child: FilledButton(
                  onPressed:
                      _step < 2 ? () => setState(() => _step += 1) : _finish,
                  child: Text(_step < 2 ? '下一步' : '完成'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _modeCard(_ModeItem m) {
    final selected = m.key == _mode;
    return Card(
      color: AppColors.card,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: AppDimens.spacingSm),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.divider,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: () => setState(() => _mode = m.key),
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
        child: Padding(
          padding: const EdgeInsets.all(AppDimens.cardPadding),
          child: Row(
            children: [
              Icon(
                selected ? Icons.check_circle : Icons.radio_button_unchecked,
                color: selected ? AppColors.primary : AppColors.textHint,
              ),
              const SizedBox(width: AppDimens.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.title, style: AppTextStyles.sectionTitle),
                    const SizedBox(height: 4),
                    Text(m.description, style: AppTextStyles.bodySecondary),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stepCard(Widget child) {
    return Card(
      color: AppColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimens.cardPadding,
          vertical: AppDimens.spacingMd,
        ),
        child: Center(child: child),
      ),
    );
  }

  Widget _numberField({
    required TextEditingController controller,
    required String suffix,
    required String hint,
    required ValueChanged<String> onChanged,
  }) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        suffixText: suffix,
        filled: true,
        fillColor: AppColors.background,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimens.radiusMedium),
          borderSide: BorderSide.none,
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
}