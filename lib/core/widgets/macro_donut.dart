import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/nutriments.dart';
import '../theme/app_theme.dart';

/// Share of energy from protein / fat / carbs (4 / 9 / 4 kcal per gram).
class MacroDonut extends StatelessWidget {
  const MacroDonut({
    super.key,
    required this.nutriments,
    this.size = 112,
    this.center,
  });

  final Nutriments nutriments;
  final double size;
  final Widget? center;

  @override
  Widget build(BuildContext context) {
    final colors = MacroColors.of(context);
    final segments = [
      ((nutriments.protein ?? 0) * 4, colors.protein),
      ((nutriments.fat ?? 0) * 9, colors.fat),
      ((nutriments.carbs ?? 0) * 4, colors.carbs),
    ];
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _DonutPainter(
          segments: segments,
          track: Theme.of(context).colorScheme.surfaceContainerHighest,
          stroke: size * 0.12,
        ),
        child: Center(child: center),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.segments,
    required this.track,
    required this.stroke,
  });

  final List<(double, Color)> segments;
  final Color track;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final total = segments.fold<double>(0, (a, s) => a + s.$1);
    if (total <= 0) {
      canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = track);
      return;
    }
    const gap = 0.06;
    final nonZero = segments.where((s) => s.$1 > 0).length;
    var start = -math.pi / 2;
    for (final (value, color) in segments) {
      if (value <= 0) continue;
      final sweep = math.pi * 2 * value / total;
      canvas.drawArc(
        rect,
        start + (nonZero > 1 ? gap / 2 : 0),
        math.max(sweep - (nonZero > 1 ? gap : 0), 0.01),
        false,
        paint..color = color,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => true;
}
