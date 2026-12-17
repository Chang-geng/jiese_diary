import 'package:material_ui/material_ui.dart';

import '../theme/app_text_styles.dart';

/// CustomPainter 绘制的柱状图。
///
/// [labels] 与 [values] 等长；label 为空字符串时该柱不绘制坐标标签，
/// 适合稀疏展示坐标（如 24 小时每 4 小时标注一个）。
class BarChart extends StatelessWidget {
  final List<double> values;
  final List<String> labels;
  final Color color;
  final double height;

  const BarChart({
    super.key,
    required this.values,
    required this.labels,
    required this.color,
    this.height = 160,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: CustomPaint(
        painter: _BarChartPainter(values: values, labels: labels, color: color),
      ),
    );
  }
}

class _BarChartPainter extends CustomPainter {
  final List<double> values;
  final List<String> labels;
  final Color color;

  const _BarChartPainter({
    required this.values,
    required this.labels,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) {
      return;
    }
    const labelArea = 18.0;
    final hasLabels = labels.any((l) => l.isNotEmpty);
    final chartHeight = hasLabels ? size.height - labelArea : size.height;

    var maxValue = 0.0;
    for (final v in values) {
      if (v > maxValue) {
        maxValue = v;
      }
    }

    const gap = 2.0;
    final n = values.length;
    final barWidth = (size.width - gap * (n - 1)) / n;
    final paint = Paint()..color = color;
    final radius = Radius.circular(barWidth * 0.25);

    for (var i = 0; i < n; i++) {
      final v = values[i];
      final barHeight = maxValue == 0 ? 0.0 : (v / maxValue) * chartHeight;
      final x = i * (barWidth + gap);
      final y = chartHeight - barHeight;
      final rect = Rect.fromLTWH(x, y, barWidth, barHeight);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, radius), paint);

      if (hasLabels && labels[i].isNotEmpty) {
        final tp = TextPainter(
          text: TextSpan(text: labels[i], style: AppTextStyles.chartLabel),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(
          canvas,
          Offset(x + barWidth / 2 - tp.width / 2, size.height - tp.height),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.labels != labels ||
      oldDelegate.color != color;
}
