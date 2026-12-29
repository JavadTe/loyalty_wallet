import 'package:barcode_widget/barcode_widget.dart';

enum LoyaltyBarcodeFormat {
  code128,
  code39,
  code93,
  codabar,
  ean8,
  ean13,
  itf14,
  upcA,
  upcE,
  qrCode,
  dataMatrix,
  pdf417,
  aztec;

  static LoyaltyBarcodeFormat fromStorage(String? value) {
    if (value == 'itf') {
      return LoyaltyBarcodeFormat.itf14;
    }

    return LoyaltyBarcodeFormat.values.firstWhere(
      (format) => format.name == value,
      orElse: () => LoyaltyBarcodeFormat.code128,
    );
  }

  Barcode get barcode {
    return switch (this) {
      LoyaltyBarcodeFormat.code128 => Barcode.code128(),
      LoyaltyBarcodeFormat.code39 => Barcode.code39(),
      LoyaltyBarcodeFormat.code93 => Barcode.code93(),
      LoyaltyBarcodeFormat.codabar => Barcode.codabar(),
      LoyaltyBarcodeFormat.ean8 => Barcode.ean8(),
      LoyaltyBarcodeFormat.ean13 => Barcode.ean13(),
      LoyaltyBarcodeFormat.itf14 => Barcode.itf14(),
      LoyaltyBarcodeFormat.upcA => Barcode.upcA(),
      LoyaltyBarcodeFormat.upcE => Barcode.upcE(),
      LoyaltyBarcodeFormat.qrCode => Barcode.qrCode(),
      LoyaltyBarcodeFormat.dataMatrix => Barcode.dataMatrix(),
      LoyaltyBarcodeFormat.pdf417 => Barcode.pdf417(),
      LoyaltyBarcodeFormat.aztec => Barcode.aztec(),
    };
  }

  bool get isTwoDimensional {
    return switch (this) {
      LoyaltyBarcodeFormat.qrCode ||
      LoyaltyBarcodeFormat.dataMatrix ||
      LoyaltyBarcodeFormat.pdf417 ||
      LoyaltyBarcodeFormat.aztec => true,
      _ => false,
    };
  }
}
