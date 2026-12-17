import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rhythm_app/main.dart';
import 'package:rhythm_app/models/record_model.dart';
import 'package:rhythm_app/providers/record_providers.dart';

void main() {
  testWidgets('主导航框架与今日页冒烟测试', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          selectedDateRecordsProvider.overrideWith(
            (ref) async => <RecordModel>[],
          ),
          allRecordsProvider.overrideWith(
            (ref) async => <RecordModel>[],
          ),
        ],
        child: const RhythmApp(),
      ),
    );

    // 底部 4 个 Tab 标签均存在。
    expect(find.widgetWithText(NavigationDestination, '今日'), findsOneWidget);
    expect(find.widgetWithText(NavigationDestination, '节律'), findsOneWidget);
    expect(find.widgetWithText(NavigationDestination, '静心'), findsOneWidget);
    expect(find.widgetWithText(NavigationDestination, '我的'), findsOneWidget);

    // 今日页渲染了“最近记录”区块。
    await tester.pumpAndSettle();
    expect(find.text('最近记录'), findsOneWidget);

    // 切换到「节律」，展示活跃度热力图与排行榜入口。
    await tester.tap(find.widgetWithText(NavigationDestination, '节律'));
    await tester.pumpAndSettle();
    expect(find.text('近 15 周活跃度'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('排行榜'), 200);
    expect(find.text('排行榜'), findsOneWidget);

    // 进入排行榜，验证双榜切换。
    await tester.tap(find.text('排行榜'));
    await tester.pumpAndSettle();
    expect(find.text('自律排行榜'), findsOneWidget);
    expect(find.text('魔丸排行榜'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('记录字段'), 200);
    expect(find.text('记录字段'), findsOneWidget);

    // 切换到「我的」，展示个人档案与数据洞察看板。
    await tester.tap(find.widgetWithText(NavigationDestination, '我的'));
    await tester.pumpAndSettle();
    expect(find.text('数据洞察'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('总次数'), 200);
    expect(find.text('总次数'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('日期趋势'), 200);
    expect(find.text('日期趋势'), findsOneWidget);
  });
}
