import '../../../core/models/product.dart';

/// A suggested amount for a product ("100 g", "1 serving", "whole package").
class QuickPortion {
  const QuickPortion(this.kind, this.amount);

  final QuickPortionKind kind;
  final double amount;

  @override
  bool operator ==(Object other) =>
      other is QuickPortion && other.kind == kind && other.amount == amount;

  @override
  int get hashCode => Object.hash(kind, amount);

  @override
  String toString() => 'QuickPortion($kind, $amount)';
}

enum QuickPortionKind { hundred, serving, package }

/// 100 always; serving and package when known and different from the rest.
List<QuickPortion> quickPortionsFor(Product product) {
  final portions = [const QuickPortion(QuickPortionKind.hundred, 100)];
  final serving = product.servingQuantity;
  final package = product.packageQuantity;
  if (serving != null && serving != 100 && serving != package) {
    portions.add(QuickPortion(QuickPortionKind.serving, serving));
  }
  if (package != null && package != 100) {
    portions.add(QuickPortion(QuickPortionKind.package, package));
  }
  return portions;
}

/// Portion multiplier ("2 × slice"): half steps from 0.5 to 20.
abstract final class PortionCount {
  static const min = 0.5;
  static const max = 20.0;
  static const step = 0.5;

  /// The next count up or down, clamped to [min]..[max].
  static double next(double count, {required bool up}) {
    // Snap to the step grid first, so odd values do not drift.
    final snapped = (count / step).round() * step;
    final next = up ? snapped + step : snapped - step;
    return next.clamp(min, max);
  }
}
