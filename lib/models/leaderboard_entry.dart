import 'package:material_ui/material_ui.dart';

/// 排行榜条目。
class LeaderboardEntry {
  final int rank;
  final String nickname;
  final String title;
  final Color color;
  final int days;
  final bool isMe;

  const LeaderboardEntry({
    required this.rank,
    required this.nickname,
    required this.title,
    required this.color,
    required this.days,
    required this.isMe,
  });
}
