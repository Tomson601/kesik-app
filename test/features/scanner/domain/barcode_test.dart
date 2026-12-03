import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/features/scanner/domain/barcode.dart';

void main() {
  test('normalizeBarcode accepts EAN/UPC lengths and strips separators', () {
    expect(normalizeBarcode('5900512300016'), '5900512300016');
    expect(normalizeBarcode(' 5900 5123-00016 '), '5900512300016');
    expect(normalizeBarcode('96385074'), '96385074');
  });

  test('normalizeBarcode rejects non-barcodes', () {
    expect(normalizeBarcode(null), isNull);
    expect(normalizeBarcode(''), isNull);
    expect(normalizeBarcode('12345'), isNull);
    expect(normalizeBarcode('123456789012345'), isNull);
    expect(normalizeBarcode('https://example.com'), isNull);
  });
}
