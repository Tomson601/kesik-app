import 'package:intl/intl.dart';

import 'strings.dart';

final _decimal = NumberFormat('#,##0.#', 'pl_PL');
final _integer = NumberFormat('#,##0', 'pl_PL');

/// "12,5 g", or "brak danych" when [value] is null.
String formatGrams(double? value) =>
    value == null ? S.noData : '${_decimal.format(value)} g';

/// "250 kcal", or "brak danych" when [value] is null.
String formatKcal(double? value) =>
    value == null ? S.noData : '${_integer.format(value)} kcal';

String formatNumber(double value) => _decimal.format(value);
