import 'dart:math' as math;

import '../../../core/models/nutriments.dart';
import '../../search/domain/search_text.dart';

/// One line of recognized text with its position on the photo (pixels).
class OcrLine {
  const OcrLine(
    this.text, {
    this.left = 0,
    this.top = 0,
    this.width = 0,
    this.height = 0,
  });

  final String text;
  final double left;
  final double top;
  final double width;
  final double height;

  double get centerY => top + height / 2;
  double get right => left + width;
  bool get hasBox => height > 0;

  @override
  String toString() => 'OcrLine("$text" @ $left,$top ${width}x$height)';
}

/// Values read from a nutrition table, per 100 g / ml.
class LabelNutrition {
  const LabelNutrition(this.nutriments);

  final Nutriments nutriments;

  bool get isEmpty => nutriments.isEmpty;

  /// How many of kcal / protein / fat / carbs were found.
  int get foundCount => [
    nutriments.kcal,
    nutriments.protein,
    nutriments.fat,
    nutriments.carbs,
  ].nonNulls.length;
}

const _kjPerKcal = 4.184;

enum _Macro { protein, fat, carbs }

/// Keywords (normalized: lowercase, no diacritics) per macro, Polish first.
const _keywords = {
  _Macro.protein: ['bialko', 'bialka', 'protein'],
  _Macro.fat: ['tluszcz', 'fat'],
  _Macro.carbs: ['weglowodany', 'weglowodanow', 'carbohydrate'],
};

/// Sub-rows that must not be taken for the main value ("w tym cukry").
const _subRowWords = [
  'w tym',
  'nasycon',
  'cukr',
  'saturat',
  'sugar',
  'jednonienasyc',
  'wielonienasyc',
  'polyol',
  'skrobi',
];

final _number = RegExp(
  r'(\d+(?:[.,]\d+)?)\s*(%|kcal|kj|g\b|mg\b)?',
  caseSensitive: false,
);

/// Reads kcal, protein, fat and carbs per 100 g / ml from OCR [lines] of a
/// nutrition table.
///
/// Labels list values per 100 g first and per portion / %RI after, so the
/// first number to the right of a label in the same row is taken. ML Kit
/// often returns columns as separate lines; rows are matched by position.
/// Values out of range are dropped: the user always checks the result.
LabelNutrition parseNutritionLabel(List<OcrLine> lines) {
  final cleaned = [
    for (final l in lines)
      if (l.text.trim().isNotEmpty) l,
  ];
  return LabelNutrition(
    Nutriments(
      kcal: _energy(cleaned),
      protein: _macro(cleaned, _Macro.protein),
      fat: _macro(cleaned, _Macro.fat),
      carbs: _macro(cleaned, _Macro.carbs),
    ),
  );
}

/// Convenience for plain text (one label per line, no positions).
LabelNutrition parseNutritionLabelText(String text) =>
    parseNutritionLabel([for (final l in text.split('\n')) OcrLine(l)]);

String _norm(String text) => normalizeForSearch(text);

bool _isSubRow(String normalized) =>
    _subRowWords.any((w) => normalized.contains(w));

/// Lines in the same visual row as [line], left to right, starting with
/// [line] itself. Without positions only the line itself.
List<OcrLine> _row(List<OcrLine> lines, OcrLine line) {
  if (!line.hasBox) return [line];
  final tolerance = line.height * 0.6;
  final row = [
    for (final other in lines)
      if (identical(other, line) ||
          (other.hasBox &&
              other.left >= line.left &&
              (other.centerY - line.centerY).abs() <= tolerance))
        other,
  ]..sort((a, b) => a.left.compareTo(b.left));
  return row;
}

/// Numbers in [text] that are not percentages, with their unit.
Iterable<(double, String?)> _numbers(String text) sync* {
  for (final m in _number.allMatches(text.toLowerCase())) {
    final unit = m.group(2);
    if (unit == '%') continue;
    final value = double.tryParse(m.group(1)!.replaceAll(',', '.'));
    if (value != null) yield (value, unit);
  }
}

double? _macro(List<OcrLine> lines, _Macro macro) {
  for (final line in lines) {
    final norm = _norm(line.text);
    final keyword = _keywords[macro]!.firstWhere(
      norm.contains,
      orElse: () => '',
    );
    if (keyword.isEmpty || _isSubRow(norm)) continue;
    // "Tłuszcz 12 g": only text after the keyword counts on the label line.
    for (final (i, part) in _row(lines, line).indexed) {
      final text = i == 0 ? _afterKeyword(part.text, keyword) : part.text;
      final value = _numbers(text).firstOrNull?.$1;
      if (value != null) return value <= 100 ? value : null;
    }
  }
  return null;
}

/// The part of [text] after [keyword] ("Węglowodany:12,5g" -> ":12,5g").
String _afterKeyword(String text, String keyword) {
  final index = _foldSameLength(text).indexOf(keyword);
  return index < 0 ? text : text.substring(index + keyword.length);
}

const _polish = {
  'ą': 'a', 'ć': 'c', 'ę': 'e', 'ł': 'l', 'ń': 'n', 'ó': 'o', 'ś': 's', //
  'ź': 'z', 'ż': 'z',
};

/// Lowercase without Polish diacritics, keeping character positions.
String _foldSameLength(String text) =>
    text.toLowerCase().split('').map((c) => _polish[c] ?? c).join();

double? _energy(List<OcrLine> lines) {
  // Reading order: rows top to bottom, then left to right.
  final ordered = [...lines]
    ..sort((a, b) {
      if (a.hasBox && b.hasBox) {
        final sameRow =
            (a.centerY - b.centerY).abs() <= math.min(a.height, b.height) * 0.6;
        if (!sameRow) return a.centerY.compareTo(b.centerY);
        return a.left.compareTo(b.left);
      }
      return 0;
    });
  final text = ordered.map((l) => l.text.toLowerCase()).join('\n');

  // "kJ/kcal 1046/250" or "1046 kJ / 250 kcal" in either order.
  final pair = RegExp(
    r'kj\s*/\s*kcal\D{0,12}?(\d+(?:[.,]\d+)?)\s*/\s*(\d+(?:[.,]\d+)?)',
  ).firstMatch(text);
  if (pair != null) return _kcalOk(_parse(pair.group(2)!));

  final kcal = RegExp(r'(\d+(?:[.,]\d+)?)\s*kcal').firstMatch(text);
  if (kcal != null) return _kcalOk(_parse(kcal.group(1)!));
  final kcalAfter = RegExp(r'kcal\s*[:\-]?\s*(\d+(?:[.,]\d+)?)')
      .firstMatch(text);
  if (kcalAfter != null) return _kcalOk(_parse(kcalAfter.group(1)!));

  final kj = RegExp(r'(\d+(?:[.,]\d+)?)\s*kj').firstMatch(text);
  if (kj != null) return _kcalOk(_parse(kj.group(1)!) / _kjPerKcal);
  return null;
}

double _parse(String s) => double.parse(s.replaceAll(',', '.'));

double? _kcalOk(double kcal) =>
    kcal >= 0 && kcal <= 900 ? (kcal * 10).round() / 10 : null;
