import 'package:intl/intl.dart';

import 'models/nutrition_unit.dart';
import 'strings.dart';

// Polish typography groups thousands only from 5 digits up ("1878",
// "12 345"); intl ignores CLDR's minimumGroupingDigits, so pick the pattern.
final _decimalGrouped = NumberFormat('#,##0.#', 'pl_PL');
final _decimalPlain = NumberFormat('0.#', 'pl_PL');
final _integerGrouped = NumberFormat('#,##0', 'pl_PL');
final _integerPlain = NumberFormat('0', 'pl_PL');

String _decimal(double v) =>
    (v.abs() >= 9999.95 ? _decimalGrouped : _decimalPlain).format(v);

String _integer(double v) =>
    (v.abs() >= 9999.5 ? _integerGrouped : _integerPlain).format(v);

/// "12,5 g", or "brak danych" when [value] is null.
String formatGrams(double? value) =>
    value == null ? S.noData : '${_decimal(value)} g';

/// "250 kcal", or "brak danych" when [value] is null.
String formatKcal(double? value) =>
    value == null ? S.noData : '${_integer(value)} kcal';

/// "12,5" / "1878" / "12 345,5".
String formatNumber(double value) => _decimal(value);

/// "250 ml" / "12,5 g", or "brak danych" when [value] is null.
String formatAmount(double? value, NutritionUnit unit) =>
    value == null ? S.noData : '${_decimal(value)} ${unit.symbol}';

/// "1878" / "12 345" (no decimals).
String formatInteger(double value) => _integer(value);
