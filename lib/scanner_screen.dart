import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'loyalty_barcode_format.dart';

class ScannedBarcode {
  final String value;
  final LoyaltyBarcodeFormat format;

  const ScannedBarcode({required this.value, required this.format});
}

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final MobileScannerController controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: const [
      BarcodeFormat.code128,
      BarcodeFormat.code39,
      BarcodeFormat.code93,
      BarcodeFormat.codabar,
      BarcodeFormat.ean8,
      BarcodeFormat.ean13,
      BarcodeFormat.itf14,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
      BarcodeFormat.qrCode,
      BarcodeFormat.dataMatrix,
      BarcodeFormat.pdf417,
      BarcodeFormat.aztec,
    ],
  );
  bool hasScanned = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _handleBarcode(BarcodeCapture capture) async {
    if (hasScanned) return;

    final barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final barcodeValue = barcodes.first.rawValue;
    if (barcodeValue == null || barcodeValue.isEmpty) return;

    setState(() {
      hasScanned = true;
    });
    await controller.stop();

    if (!mounted) return;

    Navigator.pop(
      context,
      ScannedBarcode(
        value: barcodeValue,
        format: _toLoyaltyFormat(barcodes.first.format),
      ),
    );
  }

  LoyaltyBarcodeFormat _toLoyaltyFormat(BarcodeFormat format) {
    return switch (format) {
      BarcodeFormat.code39 => LoyaltyBarcodeFormat.code39,
      BarcodeFormat.code93 => LoyaltyBarcodeFormat.code93,
      BarcodeFormat.codabar => LoyaltyBarcodeFormat.codabar,
      BarcodeFormat.ean8 => LoyaltyBarcodeFormat.ean8,
      BarcodeFormat.ean13 => LoyaltyBarcodeFormat.ean13,
      BarcodeFormat.itf14 => LoyaltyBarcodeFormat.itf14,
      BarcodeFormat.upcA => LoyaltyBarcodeFormat.upcA,
      BarcodeFormat.upcE => LoyaltyBarcodeFormat.upcE,
      BarcodeFormat.qrCode => LoyaltyBarcodeFormat.qrCode,
      BarcodeFormat.dataMatrix => LoyaltyBarcodeFormat.dataMatrix,
      BarcodeFormat.pdf417 => LoyaltyBarcodeFormat.pdf417,
      BarcodeFormat.aztec => LoyaltyBarcodeFormat.aztec,
      _ => LoyaltyBarcodeFormat.code128,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Scan Barcode'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: controller.toggleTorch,
            icon: const Icon(Icons.flashlight_on_outlined),
            tooltip: 'Toggle flashlight',
          ),
          IconButton(
            onPressed: controller.switchCamera,
            icon: const Icon(Icons.cameraswitch_outlined),
            tooltip: 'Switch camera',
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(controller: controller, onDetect: _handleBarcode),

          if (hasScanned)
            const Center(child: CircularProgressIndicator(color: Colors.white)),

          Center(
            child: Container(
              width: 280,
              height: 180,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 3),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),

          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(
                24,
                24,
                24,
                24 + MediaQuery.viewPaddingOf(context).bottom,
              ),
              color: Colors.black.withValues(alpha: 0.65),
              child: const Text(
                'Point your camera at the barcode',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
