import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';

/// 内置静心语录。
const List<String> kCalmQuotes = [
  '静下来，听见自己的呼吸。',
  '把注意力拉回当下，此刻即全部。',
  '每一次呼吸，都是一次温柔的归来。',
  '不评判，不抗拒，只是觉察。',
  '心若不动，风又奈何。',
  '你比想象中更有力量。',
];

/// 随机取一句静心语录。
String randomCalmQuote() => kCalmQuotes[Random().nextInt(kCalmQuotes.length)];

/// 离线静心卡片：本地语录 + 4-7-8 呼吸引导。
class OfflineCalmCard extends StatelessWidget {
  final String quote;

  const OfflineCalmCard({super.key, required this.quote});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppDimens.cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('静心语录', style: AppTextStyles.sectionTitle),
                const SizedBox(height: AppDimens.spacingSm),
                Text(quote, style: AppTextStyles.body),
                const SizedBox(height: AppDimens.spacingLg),
                const Text('4-7-8 呼吸引导', style: AppTextStyles.sectionTitle),
                const SizedBox(height: AppDimens.spacingSm),
                _breathRow('吸气', '4 秒'),
                _breathRow('屏息', '7 秒'),
                _breathRow('呼气', '8 秒'),
                const SizedBox(height: AppDimens.spacingSm),
                const Text(
                  '重复 3-4 轮，帮助平复心绪。',
                  style: AppTextStyles.bodySecondary,
                ),
              ],
            ),
          ),
          const Positioned(
            top: AppDimens.spacingSm,
            right: AppDimens.spacingSm,
            child: _OfflineTag(),
          ),
        ],
      ),
    );
  }

  Widget _breathRow(String label, String seconds) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppDimens.spacingXs),
      child: Row(
        children: [
          Text(label, style: AppTextStyles.bodySecondary),
          const Spacer(),
          Text(
            seconds,
            style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _OfflineTag extends StatelessWidget {
  const _OfflineTag();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.spacingSm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(AppDimens.radiusSmall),
      ),
      child: Text(
        '离线静心模式',
        style: AppTextStyles.hint.copyWith(color: AppColors.primary),
      ),
    );
  }
}
