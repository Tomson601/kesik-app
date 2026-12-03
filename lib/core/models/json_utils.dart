/// Parses a JSON value that should be a number but may arrive as a string
/// (Open Food Facts sometimes sends "12,5" or "12.5"). Returns null when the
/// value is missing or not a valid number.
double? parseNullableDouble(Object? value) {
  if (value == null) return null;
  if (value is num) return value.isFinite ? value.toDouble() : null;
  if (value is String) {
    final normalized = value.trim().replaceAll(',', '.');
    if (normalized.isEmpty) return null;
    final parsed = double.tryParse(normalized);
    return (parsed != null && parsed.isFinite) ? parsed : null;
  }
  return null;
}

/// Returns a trimmed string, or null for missing / blank values.
String? parseNullableString(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}
