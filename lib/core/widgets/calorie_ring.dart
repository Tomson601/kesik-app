import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../strings.dart';
import '../theme/app_theme.dart';

/// Ring showing eaten energy, against a daily goal when one is set.
class CalorieRing extends StatelessWidget {
  const CalorieRing({
    super.key,
    required this.eaten,
    this.goal,
    this.size = 168,
  });

  final double eaten;
  final double? goal;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = MacroColors.of(context);
    final goal = this.goal;
    final hasGoal = goal != null && goal > 0;
    final progress = hasGoal ? eaten / goal : 0.0;
    final over = hasGoal && eaten > goal;
    final remaining = hasGoal ? (goal - eaten).abs() : eaten;

    return SizedBox.square(
      dimension: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: progress.clamp(0, 1).toDouble()),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, value, child) => CustomPaint(
          painter: _RingPainter(
            progress: value,
            track: theme.colorScheme.surfaceContainerHighest,
            color: over ? theme.colorScheme.error : colors.kcal,
            stroke: size * 0.085,
          ),
          child: child,
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                formatInteger(remaining),
                style: theme.textTheme.headlineLarge?.copyWith(
                  color: over ? theme.colorScheme.error : null,
                ),
              ),
              Text(
                !hasGoal
                    ? S.kcalEaten
                    : over
                    ? S.kcalOver
                    : S.kcalLeft,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.track,
    required this.color,
    required this.stroke,
  });

  final double progress;
  final Color track;
  final Color color;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(arcRect, 0, math.pi * 2, false, paint..color = track);
    if (progress > 0) {
      canvas.drawArc(
        arcRect,
        -math.pi / 2,
        math.pi * 2 * progress,
        false,
        paint..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color || old.track != track;
}
