import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/strings.dart';
import '../../diary/domain/meal_type.dart';
import '../../product/presentation/product_screen.dart';
import '../domain/barcode.dart';
import 'barcode_input_dialog.dart';

/// Camera barcode scanner. The camera (and its permission prompt) starts only
/// when this screen is opened.
class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key, this.mealType, this.returnBarcode = false});

  /// Meal to preselect on the product screen.
  final MealType? mealType;

  /// Pop with the scanned barcode instead of opening the product.
  final bool returnBarcode;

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
    if (widget.returnBarcode) {
      Navigator.of(context).pop(code);
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => ProductScreen(barcode: code, mealType: widget.mealType),
      ),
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
          ValueListenableBuilder(
            valueListenable: _controller,
            builder: (context, state, _) {
              if (state.torchState == TorchState.unavailable) {
                return const SizedBox.shrink();
              }
              return IconButton(
                tooltip: S.torch,
                icon: Icon(
                  state.torchState == TorchState.on
                      ? Icons.flash_on_rounded
                      : Icons.flash_off_rounded,
                ),
                onPressed: _controller.toggleTorch,
              );
            },
          ),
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
          // Hide the frame when the camera failed (error view is shown).
          ValueListenableBuilder(
            valueListenable: _controller,
            builder: (context, state, _) {
              if (state.error != null) return const SizedBox.shrink();
              return const Stack(
                fit: StackFit.expand,
                children: [
                  IgnorePointer(child: _ScanFrame()),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(padding: EdgeInsets.all(32), child: _Hint()),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Dimmed overlay with a rounded window and corner marks.
class _ScanFrame extends StatelessWidget {
  const _ScanFrame();

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _ScanFramePainter(Theme.of(context).colorScheme.primary),
  );
}

class _ScanFramePainter extends CustomPainter {
  _ScanFramePainter(this.accent);

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width * 0.8;
    final height = width * 0.6;
    final window = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: size.center(Offset.zero).translate(0, -size.height * 0.05),
        width: width,
        height: height,
      ),
      const Radius.circular(24),
    );
    final overlay = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(window)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(overlay, Paint()..color = Colors.black54);

    final corner = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    const len = 36.0;
    final r = window.outerRect;
    for (final (o, dx, dy) in [
      (r.topLeft, 1.0, 1.0),
      (r.topRight, -1.0, 1.0),
      (r.bottomLeft, 1.0, -1.0),
      (r.bottomRight, -1.0, -1.0),
    ]) {
      final path = Path()
        ..moveTo(o.dx, o.dy + dy * len)
        ..lineTo(o.dx, o.dy + dy * 12)
        ..quadraticBezierTo(o.dx, o.dy, o.dx + dx * 12, o.dy)
        ..lineTo(o.dx + dx * len, o.dy);
      canvas.drawPath(path, corner);
    }
  }

  @override
  bool shouldRepaint(_ScanFramePainter old) => old.accent != accent;
}

class _Hint extends StatelessWidget {
  const _Hint();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
