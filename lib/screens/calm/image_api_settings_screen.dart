import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/settings_providers.dart';
import '../../services/settings_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';

/// 图库接口设置：修改随机图片 API 基础地址与默认目录筛选。
class ImageApiSettingsScreen extends ConsumerStatefulWidget {
  const ImageApiSettingsScreen({super.key});

  @override
  ConsumerState<ImageApiSettingsScreen> createState() =>
      _ImageApiSettingsScreenState();
}

class _ImageApiSettingsScreenState extends ConsumerState<ImageApiSettingsScreen> {
  final TextEditingController _apiUrlController = TextEditingController();
  final TextEditingController _dirController = TextEditingController();
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final url = await ref.read(randomImageApiUrlProvider.future);
    final dir = await ref.read(randomImageDirProvider.future);
    if (!mounted) return;
    setState(() {
      _apiUrlController.text = url;
      _dirController.text = dir;
      _loaded = true;
    });
  }

  @override
  void dispose() {
    _apiUrlController.dispose();
    _dirController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await saveRandomImageSettings(
      ref,
      apiUrl: _apiUrlController.text.trim(),
      dir: _dirController.text.trim(),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('已保存图库接口设置')));
    Navigator.of(context).pop();
  }

  void _restoreDefault() {
    setState(() {
      _apiUrlController.text = SettingsService.defaultRandomImageApiUrl;
      _dirController.text = SettingsService.defaultRandomImageDir;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('图库接口设置')),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(AppDimens.pagePadding),
              children: [
                const Text(
                  '配置静心图库的随机图片 API 与默认目录筛选。',
                  style: AppTextStyles.bodySecondary,
                ),
                const SizedBox(height: AppDimens.spacingLg),
                _fieldLabel('API 基础地址'),
                _textField(_apiUrlController, 'https://img-api.xxx.workers.dev'),
                const SizedBox(height: AppDimens.spacingLg),
                _fieldLabel('默认目录筛选（留空表示全部）'),
                _textField(_dirController, '例如：风景'),
                const SizedBox(height: AppDimens.spacingLg),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _restoreDefault,
                        child: const Text('恢复默认'),
                      ),
                    ),
                    const SizedBox(width: AppDimens.spacingMd),
                    Expanded(
                      child: FilledButton(
                        onPressed: _save,
                        child: const Text('保存'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _fieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimens.spacingSm),
      child: Text(text, style: AppTextStyles.bodySecondary),
    );
  }

  Widget _textField(TextEditingController controller, String hint) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.url,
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
}
