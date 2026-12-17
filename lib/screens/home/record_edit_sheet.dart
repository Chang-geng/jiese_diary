import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/record_model.dart';
import '../../models/tag_options.dart';
import '../../providers/record_providers.dart';
import '../../providers/settings_providers.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/step_counter.dart';

const List<String> _kEmotions = ['无', '轻微', '中等', '强烈', '极强'];

/// 新增/编辑记录底部弹窗。
/// 字段（舒适度/持续时间/备注/URL/图片/道具/地点/情绪）受字段配置开关控制显隐。
class RecordEditSheet extends ConsumerStatefulWidget {
  final DateTime date;
  final RecordModel? initial;

  const RecordEditSheet({super.key, required this.date, this.initial});

  @override
  ConsumerState<RecordEditSheet> createState() => _RecordEditSheetState();
}

class _RecordEditSheetState extends ConsumerState<RecordEditSheet> {
  late int _count;
  late DateTime _date;
  late TimeOfDay _time;
  late int _comfort;
  late int _durationMinutes;
  late int _durationSeconds;
  String? _tag;
  String? _emotion;
  late final TextEditingController _noteController;
  late final TextEditingController _urlController;
  late final TextEditingController _locationController;
  late final TextEditingController _propsController;
  late final TextEditingController _imageController;
  late final TextEditingController _durationMinController;
  late final TextEditingController _durationSecController;

  Map<String, bool> _enabledFields = {
    'comfort_score': true,
    'duration_minutes': true,
    'note': true,
    'url': false,
    'image': false,
    'props': false,
    'location': false,
    'emotion': false,
  };

  bool get _isEditing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    final extra = initial?.extraFields ?? const <String, dynamic>{};
    _count = initial?.count ?? 1;
    _date = initial != null
        ? DateTime(initial.timestamp.year, initial.timestamp.month,
            initial.timestamp.day)
        : widget.date;
    _time = initial != null
        ? TimeOfDay.fromDateTime(initial.timestamp)
        : TimeOfDay.now();
    _comfort = initial?.comfortScore ?? 3;
    _durationMinutes = initial?.durationMinutes ?? 0;
    _durationSeconds = (extra['duration_seconds'] as num?)?.toInt() ?? 0;
    _tag = extra['tag'] as String?;
    _emotion = extra['emotion'] as String?;
    _noteController = TextEditingController(text: initial?.note ?? '');
    _urlController = TextEditingController(text: extra['url'] as String? ?? '');
    _locationController =
        TextEditingController(text: extra['location'] as String? ?? '');
    _propsController =
        TextEditingController(text: extra['props'] as String? ?? '');
    _imageController =
        TextEditingController(text: extra['image'] as String? ?? '');
    _durationMinController =
        TextEditingController(text: '${initial?.durationMinutes ?? 0}');
    _durationSecController = TextEditingController(
        text: '${(extra['duration_seconds'] as num?)?.toInt() ?? 0}');
    _loadFieldConfigs();
  }

  Future<void> _loadFieldConfigs() async {
    final configs = await ref.read(settingsServiceProvider).loadFieldConfigs();
    if (mounted) {
      setState(() {
        _enabledFields = {for (final c in configs) c.key: c.enabled};
      });
    }
  }

  @override
  void dispose() {
    _noteController.dispose();
    _urlController.dispose();
    _locationController.dispose();
    _propsController.dispose();
    _imageController.dispose();
    _durationMinController.dispose();
    _durationSecController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _date = DateTime(picked.year, picked.month, picked.day));
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) {
      setState(() => _time = picked);
    }
  }

  Future<void> _save() async {
    final timestamp = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _time.hour,
      _time.minute,
    );
    final record = RecordModel(
      id: widget.initial?.id,
      timestamp: timestamp,
      count: _count,
      durationMinutes: _durationMinutes,
      comfortScore: _comfort,
      note: _noteController.text.trim(),
      extraFields: <String, dynamic>{
        if (_tag != null) 'tag': _tag,
        if (_durationSeconds > 0) 'duration_seconds': _durationSeconds,
        if (_enabledFields['url'] ?? false)
          if (_urlController.text.trim().isNotEmpty) 'url': _urlController.text.trim(),
        if (_enabledFields['image'] ?? false)
          if (_imageController.text.trim().isNotEmpty)
            'image': _imageController.text.trim(),
        if (_enabledFields['props'] ?? false)
          if (_propsController.text.trim().isNotEmpty)
            'props': _propsController.text.trim(),
        if (_enabledFields['location'] ?? false)
          if (_locationController.text.trim().isNotEmpty)
            'location': _locationController.text.trim(),
        if (_enabledFields['emotion'] ?? false)
          if (_emotion != null) 'emotion': _emotion,
      },
    );
    await saveRecord(ref, record);
    final failed = await checkPlanFailure(ref);
    if (!mounted) {
      return;
    }
    if (failed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('次数已超过限额，计划失败')),
      );
      Navigator.of(context).pop();
      return;
    }
    final succeeded = await checkPlanSuccess(ref);
    if (!mounted) {
      return;
    }
    if (succeeded != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('🎉 计划成功！已坚持 ${succeeded.targetDays} 天')),
      );
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppDimens.cardPadding,
          AppDimens.cardPadding,
          AppDimens.cardPadding,
          AppDimens.spacingXl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_isEditing ? '编辑记录' : '新增记录', style: AppTextStyles.sectionTitle),
            const SizedBox(height: AppDimens.spacingLg),
            _fieldLabel('记录时间'),
            _buildDateTimeRow(),
            const SizedBox(height: AppDimens.spacingLg),
            _fieldLabel('起飞次数'),
            StepCounter(
              value: _count,
              min: 1,
              onChanged: (v) => setState(() => _count = v),
            ),
            const SizedBox(height: AppDimens.spacingLg),
            _fieldLabel('配菜'),
            _buildTagChips(),
            const SizedBox(height: AppDimens.spacingLg),
            if (_enabledFields['comfort_score'] ?? false) ...[
              _fieldLabel('舒适度'),
              _buildComfortRow(),
              const SizedBox(height: AppDimens.spacingLg),
            ],
            if (_enabledFields['duration_minutes'] ?? false) ...[
              _fieldLabel('持续时间'),
              _buildDurationEditor(),
              const SizedBox(height: AppDimens.spacingLg),
            ],
            if (_enabledFields['note'] ?? false) ...[
              _fieldLabel('备注'),
              _textField(_noteController, '写点什么…', maxLines: 3),
              const SizedBox(height: AppDimens.spacingLg),
            ],
            if (_enabledFields['url'] ?? false) ...[
              _fieldLabel('URL'),
              _textField(_urlController, 'https://…'),
              const SizedBox(height: AppDimens.spacingLg),
            ],
            if (_enabledFields['image'] ?? false) ...[
              _fieldLabel('图片'),
              _textField(_imageController, '图片地址（后续接入图片选择）'),
              const SizedBox(height: AppDimens.spacingLg),
            ],
            if (_enabledFields['props'] ?? false) ...[
              _fieldLabel('道具'),
              _textField(_propsController, '使用了什么道具'),
              const SizedBox(height: AppDimens.spacingLg),
            ],
            if (_enabledFields['location'] ?? false) ...[
              _fieldLabel('地点'),
              _textField(_locationController, '例如：家里、办公室'),
              const SizedBox(height: AppDimens.spacingLg),
            ],
            if (_enabledFields['emotion'] ?? false) ...[
              _fieldLabel('欲望强度'),
              _buildEmotionChips(),
              const SizedBox(height: AppDimens.spacingLg),
            ],
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _save,
                child: const Text('保存'),
              ),
            ),
          ],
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

  Widget _textField(TextEditingController controller, String hint, {int maxLines = 1}) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: AppColors.background,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimens.radiusMedium),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildDateTimeRow() {
    return Row(
      children: [
        Expanded(child: _dateButton()),
        const SizedBox(width: AppDimens.spacingSm),
        _timeButton(),
      ],
    );
  }

  Widget _dateButton() {
    String two(int n) => n.toString().padLeft(2, '0');
    final label = '${_date.year}-${two(_date.month)}-${two(_date.day)}';
    return InkWell(
      onTap: _pickDate,
      borderRadius: BorderRadius.circular(AppDimens.radiusSmall),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimens.spacingMd,
          vertical: AppDimens.spacingSm,
        ),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(AppDimens.radiusSmall),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.calendar_today, size: 20, color: AppColors.primary),
            const SizedBox(width: AppDimens.spacingSm),
            Text(label, style: AppTextStyles.body),
          ],
        ),
      ),
    );
  }

  Widget _timeButton() {
    final hh = _time.hour.toString().padLeft(2, '0');
    final mm = _time.minute.toString().padLeft(2, '0');
    return InkWell(
      onTap: _pickTime,
      borderRadius: BorderRadius.circular(AppDimens.radiusSmall),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimens.spacingMd,
          vertical: AppDimens.spacingSm,
        ),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(AppDimens.radiusSmall),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.access_time, size: 20, color: AppColors.primary),
            const SizedBox(width: AppDimens.spacingSm),
            Text('$hh:$mm', style: AppTextStyles.body),
          ],
        ),
      ),
    );
  }

  Widget _buildComfortRow() {
    return Row(
      children: [
        Expanded(
          child: Slider(
            value: _comfort.toDouble(),
            min: 1,
            max: 5,
            divisions: 4,
            label: '$_comfort',
            activeColor: AppColors.primary,
            inactiveColor: AppColors.primaryLight,
            onChanged: (v) => setState(() => _comfort = v.round()),
          ),
        ),
        const SizedBox(width: AppDimens.spacingMd),
        Text('$_comfort / 5', style: AppTextStyles.bodySecondary),
      ],
    );
  }

  Widget _buildDurationEditor() {
    String two(int n) => n.toString().padLeft(2, '0');
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: AppDimens.spacingMd),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(AppDimens.radiusMedium),
          ),
          child: Text(
            '${two(_durationMinutes)}:${two(_durationSeconds)}',
            textAlign: TextAlign.center,
            style: AppTextStyles.ringCount.copyWith(fontSize: 32),
          ),
        ),
        const SizedBox(height: AppDimens.spacingMd),
        Row(
          children: [
            Expanded(
              child: _durationField('分钟', _durationMinController, (v) {
                setState(() => _durationMinutes = v);
              }),
            ),
            const SizedBox(width: AppDimens.spacingMd),
            Expanded(
              child: _durationField('秒', _durationSecController, (v) {
                setState(() => _durationSeconds = v);
              }),
            ),
          ],
        ),
      ],
    );
  }

  Widget _durationField(
    String unit,
    TextEditingController controller,
    ValueChanged<int> onChanged,
  ) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      onChanged: (v) => onChanged(int.tryParse(v.trim()) ?? 0),
      decoration: InputDecoration(
        suffixText: unit,
        filled: true,
        fillColor: AppColors.background,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimens.radiusMedium),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildTagChips() {
    return Wrap(
      spacing: AppDimens.spacingSm,
      runSpacing: AppDimens.spacingSm,
      children: kHabitTags.map((t) => _choiceChip(
        label: t,
        selected: _tag == t,
        onTap: () => setState(() => _tag = _tag == t ? null : t),
      )).toList(),
    );
  }

  Widget _buildEmotionChips() {
    return Wrap(
      spacing: AppDimens.spacingSm,
      runSpacing: AppDimens.spacingSm,
      children: _kEmotions.map((e) => _choiceChip(
        label: e,
        selected: _emotion == e,
        onTap: () => setState(() => _emotion = _emotion == e ? null : e),
      )).toList(),
    );
  }

  Widget _choiceChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.primary,
      labelStyle: AppTextStyles.chipLabel.copyWith(
        color: selected ? Colors.white : AppColors.textPrimary,
      ),
      backgroundColor: AppColors.card,
      side: BorderSide(color: selected ? AppColors.primary : AppColors.divider),
      showCheckmark: false,
    );
  }
}
