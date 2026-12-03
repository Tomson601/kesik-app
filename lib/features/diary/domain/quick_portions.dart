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
