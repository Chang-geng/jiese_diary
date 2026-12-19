import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/leaderboard_entry.dart';
import '../../providers/settings_providers.dart';
import '../../services/leaderboard_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';

/// 榜单类型：自律（discipline） / 魔丸（impulse）。
enum _LeaderboardType { discipline, impulse }

/// 排行榜容器页：顶部切换「自律排行榜 / 魔丸排行榜」，数据来自云端接口。
class LeaderboardScreen extends ConsumerStatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  ConsumerState<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends ConsumerState<LeaderboardScreen> {
  _LeaderboardType _type = _LeaderboardType.discipline;
  late Future<List<LeaderboardEntry>> _future;

  @override
  void initState() {
    super.initState();
    _future = _fetch();
  }

  Future<List<LeaderboardEntry>> _fetch() async {
    final userId = await ref.read(userIdProvider.future);
    // 先推送本地最新天数，再拉取榜单，确保自己的自律天数不是陈旧值。
    await LeaderboardService.syncFromLocal();
    final type = _type == _LeaderboardType.discipline ? 'discipline' : 'impulse';
    return LeaderboardService.instance
        .fetchLeaderboard(type: type, userId: userId);
  }

  void _switchType(_LeaderboardType type) {
    if (type == _type) {
      return;
    }
    setState(() {
      _type = type;
      _future = _fetch();
    });
  }

  Future<void> _refresh() async {
    final future = _fetch();
    setState(() => _future = future);
    try {
      await future;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final optIn = ref.watch(optInLeaderboardProvider).valueOrNull ?? false;
    final trailingLabel =
        _type == _LeaderboardType.discipline ? '已连续' : '连续起飞';

    return Scaffold(
      appBar: AppBar(title: const Text('排行榜')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimens.pagePadding,
              AppDimens.pagePadding,
              AppDimens.pagePadding,
              AppDimens.spacingSm,
            ),
            child: SegmentedButton<_LeaderboardType>(
              segments: const [
                ButtonSegment(
                  value: _LeaderboardType.discipline,
                  label: Text('自律排行榜'),
                ),
                ButtonSegment(
                  value: _LeaderboardType.impulse,
                  label: Text('魔丸排行榜'),
                ),
              ],
              selected: {_type},
              onSelectionChanged: (selection) => _switchType(selection.first),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: FutureBuilder<List<LeaderboardEntry>>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const _CenteredList(
                      child: CircularProgressIndicator(),
                    );
                  }
                  if (snapshot.hasError) {
                    return const _CenteredList(
                      child: Text(
                        '暂时无法连接云端榜单，请检查网络',
                        style: AppTextStyles.bodySecondary,
                      ),
                    );
                  }
                  final entries = snapshot.data ?? <LeaderboardEntry>[];
                  if (entries.isEmpty) {
                    return const _CenteredList(
                      child: Text(
                        '暂无上榜数据',
                        style: AppTextStyles.bodySecondary,
                      ),
                    );
                  }
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppDimens.pagePadding,
                      0,
                      AppDimens.pagePadding,
                      AppDimens.pagePadding,
                    ),
                    children: [
                      if (!optIn) ...[
                        _optInBanner(),
                        const SizedBox(height: AppDimens.spacingMd),
                      ],
                      for (final e in entries)
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppDimens.spacingSm,
                          ),
                          child: _EntryTile(
                            entry: e,
                            trailingLabel: trailingLabel,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _optInBanner() {
    return Card(
      color: AppColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
      ),
      child: const Padding(
        padding: EdgeInsets.all(AppDimens.cardPadding),
        child: Row(
          children: [
            Icon(Icons.lock_outline, color: AppColors.textHint, size: 20),
            SizedBox(width: AppDimens.spacingSm),
            Expanded(
              child: Text(
                '你尚未参与排行榜，可在「我的」页开启匿名参与',
                style: AppTextStyles.bodySecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 使下拉刷新在空态/错误态下也可触发（保证内容可滚动）。
class _CenteredList extends StatelessWidget {
  final Widget child;
  const _CenteredList({required this.child});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(
          height: 360,
          child: Center(child: child),
        ),
      ],
    );
  }
}

class _EntryTile extends StatelessWidget {
  final LeaderboardEntry entry;
  final String trailingLabel;

  const _EntryTile({required this.entry, required this.trailingLabel});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
        side: entry.isMe
            ? const BorderSide(color: AppColors.primary, width: 1.5)
            : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDimens.cardPadding),
        child: Row(
          children: [
            SizedBox(
              width: 40,
              child: _rankWidget(entry.rank),
            ),
            const SizedBox(width: AppDimens.spacingMd),
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      entry.nickname,
                      style: AppTextStyles.sectionTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (entry.isMe) ...[
                    const SizedBox(width: AppDimens.spacingXs),
                    const Text('我', style: AppTextStyles.hint),
                  ],
                  const SizedBox(width: AppDimens.spacingSm),
                  _badgeLabel(entry.title, entry.color),
                ],
              ),
            ),
            Text(
              '$trailingLabel ${entry.days} 天',
              style: AppTextStyles.bodySecondary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _rankWidget(int rank) {
    switch (rank) {
      case 1:
        return const Icon(Icons.emoji_events, color: AppColors.rankGold, size: 26);
      case 2:
        return const Icon(Icons.emoji_events, color: AppColors.rankSilver, size: 26);
      case 3:
        return const Icon(Icons.emoji_events, color: AppColors.rankBronze, size: 26);
      default:
        return Text(
          '$rank',
          textAlign: TextAlign.center,
          style: AppTextStyles.sectionTitle.copyWith(
            color: AppColors.textSecondary,
          ),
        );
    }
  }

  Widget _badgeLabel(String title, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.spacingSm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppDimens.radiusSmall),
      ),
      child: Text(
        title,
        style: AppTextStyles.hint.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
