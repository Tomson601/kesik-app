import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/strings.dart';
import '../../product/presentation/product_screen.dart';
import '../domain/barcode.dart';
import 'barcode_input_dialog.dart';

/// Camera barcode scanner. The camera (and its permission prompt) starts only
/// when this screen is opened.
class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: const [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
    ],
  );
  bool _handled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final code = normalizeBarcode(barcode.rawValue);
      if (code != null) {
        _openProduct(code);
        return;
      }
    }
  }

  void _openProduct(String code) {
    if (_handled) return;
    _handled = true;
    _controller.stop();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => ProductScreen(barcode: code)),
    );
  }

  Future<void> _enterManually() async {
    final code = await showBarcodeInputDialog(context);
    if (code != null && mounted) _openProduct(code);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(S.scannerTitle),
        actions: [
          IconButton(
            tooltip: S.enterBarcode,
            icon: const Icon(Icons.keyboard),
            onPressed: _enterManually,
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error) => _ScannerError(
              permissionDenied:
                  error.errorCode == MobileScannerErrorCode.permissionDenied,
              onRetry: () => _controller.start(),
              onEnterManually: _enterManually,
            ),
          ),
          const Align(
            alignment: Alignment.bottomCenter,
            child: Padding(padding: EdgeInsets.all(24), child: _Hint()),
          ),
        ],
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Text(S.scannerHint, style: TextStyle(color: Colors.white)),
      ),
    );
  }
}

class _ScannerError extends StatelessWidget {
  const _ScannerError({
    required this.permissionDenied,
    required this.onRetry,
    required this.onEnterManually,
  });

  final bool permissionDenied;
  final VoidCallback onRetry;
  final VoidCallback onEnterManually;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                permissionDenied ? Icons.no_photography : Icons.videocam_off,
                size: 56,
              ),
              const SizedBox(height: 16),
              Text(
                permissionDenied
                    ? S.cameraPermissionDenied
                    : S.cameraUnavailable,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: onEnterManually,
                child: const Text(S.enterBarcode),
              ),
              const SizedBox(height: 8),
              OutlinedButton(onPressed: onRetry, child: const Text(S.retry)),
            ],
          ),
        ),
      ),
    );
  }
}
