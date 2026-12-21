/// First day of [date]'s month.
DateTime firstOfMonth(DateTime date) => DateTime(date.year, date.month);

/// Days shown in a Monday-first month calendar: whole weeks from the Monday
/// on or before the 1st to the Sunday on or after the last day.
List<DateTime> monthGrid(DateTime month) {
  final first = firstOfMonth(month);
  final start = DateTime(first.year, first.month, 1 - (first.weekday - 1));
  final last = DateTime(first.year, first.month + 1, 0);
  final end = DateTime(last.year, last.month, last.day + (7 - last.weekday));
  return [
    for (
      var d = start;
      !d.isAfter(end);
      d = DateTime(d.year, d.month, d.day + 1)
    )
      d,
  ];
}
