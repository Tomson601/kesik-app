import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Daily kcal as bars with an optional dashed goal line. Days over the goal
/// (more than [overTolerance]) use [overColor].
class KcalBarChart extends StatelessWidget {
  const KcalBarChart({
    super.key,
    required this.values,
    required this.labels,
    this.goal,
    this.height = 160,
    this.overTolerance = 0.10,
  });

  /// One value per day; null = no entries.
  final List<double?> values;

  /// Same length as [values]; empty strings are skipped.
  final List<String> labels;
  final double? goal;
  final double height;
  final double overTolerance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _KcalBarPainter(
          values: values,
          labels: labels,
          goal: goal,
          overTolerance: overTolerance,
          barColor: colors.primary,
          overColor: colors.error,
          goalColor: colors.outline,
          labelStyle: theme.textTheme.labelSmall!.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _KcalBarPainter extends CustomPainter {
  _KcalBarPainter({
    required this.values,
    required this.labels,
    required this.goal,
    required this.overTolerance,
    required this.barColor,
    required this.overColor,
    required this.goalColor,
    required this.labelStyle,
  });

  final List<double?> values;
  final List<String> labels;
  final double? goal;
  final double overTolerance;
  final Color barColor;
  final Color overColor;
  final Color goalColor;
  final TextStyle labelStyle;

  static const _labelHeight = 18.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final chartHeight = size.height - _labelHeight;
    final maxValue = [
      ...values.nonNulls,
      if (goal != null) goal! * 1.15,
      100.0,
    ].reduce(math.max);
    final slot = size.width / values.length;
    final barWidth = math.max(2.0, math.min(slot * 0.6, 28.0));
    final radius = Radius.circular(math.min(barWidth / 2, 6));

    for (var i = 0; i < values.length; i++) {
      final value = values[i];
      if (value != null && value > 0) {
        final h = chartHeight * value / maxValue;
        final x = slot * i + (slot - barWidth) / 2;
        final over = goal != null && value > goal! * (1 + overTolerance);
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(x, chartHeight - h, barWidth, h),
            topLeft: radius,
            topRight: radius,
          ),
          Paint()..color = over ? overColor : barColor,
        );
      }
      final label = i < labels.length ? labels[i] : '';
      if (label.isNotEmpty) {
        final tp = TextPainter(
          text: TextSpan(text: label, style: labelStyle),
          textDirection: TextDirection.ltr,
        )..layout();
        final x = (slot * i + slot / 2 - tp.width / 2).clamp(
          0.0,
          size.width - tp.width,
        );
        tp.paint(canvas, Offset(x, chartHeight + 4));
      }
    }

    if (goal != null) {
      final y = chartHeight - chartHeight * goal! / maxValue;
      final paint = Paint()
        ..color = goalColor
        ..strokeWidth = 1.5;
      const dash = 6.0;
      for (var x = 0.0; x < size.width; x += dash * 2) {
        canvas.drawLine(
          Offset(x, y),
          Offset(math.min(x + dash, size.width), y),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_KcalBarPainter old) =>
      old.values != values || old.goal != goal || old.barColor != barColor;
}

/// Weight over time: a line through measurements placed by date between
/// [from] and [to], with the min / max weight labelled.
class WeightChart extends StatelessWidget {
  const WeightChart({
    super.key,
    required this.points,
    required this.from,
    required this.to,
    required this.formatValue,
    this.height = 140,
  });

  final List<(DateTime, double)> points;
  final DateTime from;
  final DateTime to;
  final String Function(double) formatValue;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _WeightPainter(
          points: points,
          from: from,
          to: to,
          formatValue: formatValue,
          lineColor: theme.colorScheme.primary,
          gridColor: theme.colorScheme.outlineVariant,
          labelStyle: theme.textTheme.labelSmall!.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _WeightPainter extends CustomPainter {
  _WeightPainter({
    required this.points,
    required this.from,
    required this.to,
    required this.formatValue,
    required this.lineColor,
    required this.gridColor,
    required this.labelStyle,
  });

  final List<(DateTime, double)> points;
  final DateTime from;
  final DateTime to;
  final String Function(double) formatValue;
  final Color lineColor;
  final Color gridColor;
  final TextStyle labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final weights = points.map((p) => p.$2);
    final minW = weights.reduce(math.min);
    final maxW = weights.reduce(math.max);
    // At least 2 kg of vertical span so small changes do not look dramatic.
    final mid = (minW + maxW) / 2;
    final span = math.max(maxW - minW, 2.0) * 1.2;
    final low = mid - span / 2;

    TextPainter label(String text) => TextPainter(
      text: TextSpan(text: text, style: labelStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    final maxLabel = label(formatValue(maxW));
    final minLabel = label(formatValue(minW));
    final left = math.max(maxLabel.width, minLabel.width) + 8;
    final width = size.width - left - 6;
    final totalDays = math.max(1, to.difference(from).inDays);

    Offset at(DateTime d, double w) => Offset(
      left + width * (d.difference(from).inDays / totalDays).clamp(0.0, 1.0),
      size.height - 6 - (size.height - 12) * (w - low) / span,
    );

    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (final (w, tp) in [(maxW, maxLabel), (minW, minLabel)]) {
      final y = at(from, w).dy;
      canvas.drawLine(Offset(left, y), Offset(size.width, y), grid);
      tp.paint(canvas, Offset(0, y - tp.height / 2));
      if (minW == maxW) break;
    }

    final offsets = [for (final (d, w) in points) at(d, w)];
    final line = Paint()
      ..color = lineColor
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(Path()..addPolygon(offsets, false), line);
    final dot = Paint()..color = lineColor;
    for (final o in offsets) {
      canvas.drawCircle(o, 4, dot);
    }
  }

  @override
  bool shouldRepaint(_WeightPainter old) =>
      old.points != points || old.lineColor != lineColor;
}
