/// Normalizes user / scanner input to a barcode string, or null if it does
/// not look like an EAN-8, EAN-13, UPC-A/E or GTIN-14 code.
String? normalizeBarcode(String? raw) {
  if (raw == null) return null;
  final digits = raw.replaceAll(RegExp(r'[\s-]'), '');
  if (!RegExp(r'^\d{6,14}$').hasMatch(digits)) return null;
  return digits;
}
