/// Diary days are stored as `yyyy-MM-dd` in local time.
String diaryDateKey(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Strips the time part.
DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);
