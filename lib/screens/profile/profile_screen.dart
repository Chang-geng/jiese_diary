import 'package:material_ui/material_ui.dart';

import '../../theme/app_dimens.dart';
import '../insights/insights_section.dart';
import 'profile_card.dart';

/// 「我的」页：个人档案与称号 + 数据洞察看板。
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('我的')),
      body: ListView(
        padding: const EdgeInsets.all(AppDimens.pagePadding),
        children: const [
          ProfileCard(),
          SizedBox(height: AppDimens.spacingMd),
          InsightsSection(),
        ],
      ),
    );
  }
}
