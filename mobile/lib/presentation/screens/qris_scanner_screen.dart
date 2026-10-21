import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:peggy/domain/services/qris_parser.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';

class QrisScannerScreen extends StatefulWidget {
  const QrisScannerScreen({super.key});

  @override
  State<QrisScannerScreen> createState() => _QrisScannerScreenState();
}

class _QrisScannerScreenState extends State<QrisScannerScreen> {
  late MobileScannerController controller;
  bool _isScanComplete = false;

  @override
  void initState() {
    super.initState();
    controller = MobileScannerController(
      facing: CameraFacing.back,
      torchEnabled: false,
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void _handleDetect(BarcodeCapture capture) {
    if (_isScanComplete) return;

    final List<Barcode> barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final barcode = barcodes.first;
    final rawValue = barcode.rawValue;

    if (rawValue == null) return;

    setState(() {
      _isScanComplete = true;
    });

    // Parse QRIS data
    final qrisData = QrisParser.parseQris(rawValue);

    if (qrisData.isValid) {
      // Return parsed data to previous screen
      Navigator.pop(context, qrisData);
    } else {
      // Show error and allow retry
      setState(() {
        _isScanComplete = false;
      });
      _showError('Invalid QRIS code. Please try again.');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _toggleFlash() {
    setState(() {
      controller.toggleTorch();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n?.addTransaction ?? 'Scan QRIS'),
        centerTitle: true,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _toggleFlash,
            icon: const Icon(Icons.flash_off),
          ),
        ],
      ),
      body: Stack(
        children: [
          // Camera scanner
          MobileScanner(controller: controller, onDetect: _handleDetect),

          // Overlay with scanning frame
          Container(
            color: Colors.black.withValues(alpha: 0.3),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Top half - dimmed
                Expanded(child: Container()),

                // Middle - scanning frame
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: Theme.of(context).primaryColor,
                          width: 3,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Stack(
                        children: [
                          // Animated corner brackets
                          _buildCornerBracket(top: 0, left: 0, rotateDeg: 0),
                          _buildCornerBracket(top: 0, right: 0, rotateDeg: 1),
                          _buildCornerBracket(bottom: 0, left: 0, rotateDeg: 3),
                          _buildCornerBracket(
                            bottom: 0,
                            right: 0,
                            rotateDeg: 2,
                          ),

                          // Center scanning animation
                          Center(
                            child: SizedBox(
                              width: 100,
                              height: 100,
                              child: TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0, end: 1),
                                duration: const Duration(seconds: 2),
                                curve: Curves.easeInOut,
                                onEnd: () {},
                                builder: (context, value, child) {
                                  return Opacity(
                                    opacity: 0.5 + (value * 0.5),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        border: Border.all(
                                          color: Theme.of(context).primaryColor,
                                          width: 2,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Bottom half - dimmed
                Expanded(child: Container()),
              ],
            ),
          ),

          // Bottom instruction text
          Positioned(
            bottom: 40,
            left: 20,
            right: 20,
            child: Text(
              'Point camera at QRIS code',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w500,
                shadows: [
                  Shadow(
                    blurRadius: 4,
                    color: Colors.black.withValues(alpha: 0.7),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCornerBracket({
    double? top,
    double? bottom,
    double? left,
    double? right,
    int rotateDeg = 0,
  }) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: Transform.rotate(
        angle: (rotateDeg * 3.14159) / 2,
        child: SizedBox(
          width: 24,
          height: 24,
          child: CustomPaint(
            painter: CornerBracketPainter(
              color: Theme.of(context).primaryColor,
            ),
          ),
        ),
      ),
    );
  }
}

class CornerBracketPainter extends CustomPainter {
  final Color color;

  CornerBracketPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    const strokeLength = 8.0;

    // Horizontal line
    canvas.drawLine(const Offset(0, 0), const Offset(strokeLength, 0), paint);

    // Vertical line
    canvas.drawLine(const Offset(0, 0), const Offset(0, strokeLength), paint);
  }

  @override
  bool shouldRepaint(CornerBracketPainter oldDelegate) => false;
}
