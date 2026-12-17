# Flutter 项目开发规范与架构约束 (AGENTS.md)

## 1. 项目概述
本项目是一款纯本地存储的个人习惯与生理节律记录、数据洞察跨平台应用（无后端服务器，数据仅保存在本地设备）。
视觉风格为：极简清爽卡片式设计，浅灰背景 (`#F5F7FA`)，纯白大圆角卡片 (`BorderRadius.circular(16)`)，主色调为低饱和天蓝色 (`#5B9DF9`)。

## 2. 技术栈锁定（严禁随意引入冷门第三方库）
- **框架与语言**: Flutter (Material 3) + Dart (启用严格空安全)。
- **状态管理**: 统一使用 `flutter_riverpod`（或 `provider`，保持全局唯一，严禁混用多种状态管理库）。
- **本地存储**:
  - 主记录表使用 `sqflite`（原生 SQLite 封装，稳定可靠）。
  - 自定义字段配置（开关状态、排序）及节律限额配置使用 `shared_preferences`。
- **动态扩展字段设计**: 截图包含“舒适度、持续时间、备注、URL、图片、道具、地点、情绪”等可动态开关的自定义字段。为避免频繁修改 SQLite 表结构，`records` 表仅保留核心固定列（`id`, `timestamp`, `count`, `duration_minutes`, `comfort_score`, `note`），其余所有动态字段统一序列化为 JSON 字符串存入 `extra_fields_json` 列。
- **图表实现**: 优先使用 Flutter 原生 `CustomPainter` 自绘（进度圆环、GitHub 风格日历热力图、简洁柱状图），确保 100% 还原 UI 样式且无第三方图表库版本冲突。

## 3. 代码组织与纯文件编辑规范
- **职责单一原则**: 严禁生成超过 300 行的巨型 Widget 文件。必须将页面、独立卡片组件、弹窗表单、自定义画笔 (`CustomPainter`) 拆分到独立文件中。
- **样式集中管理**: 严禁在业务 Widget 中硬编码颜色值、圆角大小或字号，必须统一引用 `lib/theme/` 下的全局常量（`AppColors`, `AppTextStyles`, `AppDimens`）。
- **目录结构**:
  - `lib/theme/`: `app_colors.dart`, `app_theme.dart`, `app_dimens.dart`
  - `lib/models/`: `record_model.dart`, `field_config_model.dart`, `rhythm_plan_model.dart`
  - `lib/services/`: `database_helper.dart` (sqflite), `settings_service.dart` (shared_preferences)
  - `lib/providers/`: 全局状态与数据统计逻辑
  - `lib/widgets/`: 通用组件（`progress_ring.dart`, `week_calendar_bar.dart`, `step_counter.dart`, `heatmap_grid.dart`, `bar_chart_widget.dart`）
  - `lib/screens/home/`: 今日首页、新增/编辑记录页
  - `lib/screens/rhythm/`: 节律页、限额设置页、计划模式选择页、记录字段管理页
  - `lib/screens/insights/`: 数据洞察统计页

## 4. 协作与验证约束
- 每次仅完成我指定的单个阶段任务，不要擅自修改无关文件。
- 修改 `pubspec.yaml` 添加依赖时，必须使用兼容性良好的主流稳定版本，并运行 `flutter pub get`。
- 写完代码后，必须运行 `flutter analyze` 检查静态分析错误，确保零报错（No issues found），不要主动启动模拟器。

## 5. 阶段可视化验收规则（极重要）
- **所见即所得交付**：严禁在任何阶段留下空白占位页。每个阶段完成时，当前阶段涉及的页面必须在模拟器/真机上完整渲染，支持正常点击、滑动和页面跳转。
- **内置一键演示数据 (Debug Mock Data)**：在 `SettingsService` 或首页顶部（仅 Debug 模式下显示一个小图标）提供一个“生成 30 天测试记录”的辅助方法，或首次启动时自动注入 15 条逼真的历史记录，确保热力图、最近记录和统计图表在验收时立刻呈现出饱满的视觉效果。