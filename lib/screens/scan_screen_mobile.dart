// lib/screens/scan_screen_mobile.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class ScanController {
  final void Function(String) onDetected;
  late MobileScannerController _controller;
  bool _detected = false;

  ScanController({required this.onDetected});

  MobileScannerController get controller => _controller;

  void init() {
    // Biarkan ikut orientasi device, jangan dikunci ke portrait saja
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _controller = MobileScannerController(
      facing: CameraFacing.back,
      torchEnabled: false,
    );
  }

  void onBarcodeDetect(BarcodeCapture capture) {
    if (_detected) return;
    final barcode = capture.barcodes.firstOrNull;
    if (barcode?.rawValue != null) {
      _detected = true;
      onDetected(barcode!.rawValue!);
    }
  }

  // ← tambahan: panggil ini pas user tekan "Scan Lagi"
  void resetDetection() {
    _detected = false;
  }

  void dispose() {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _controller.dispose();
  }
}

/// [quarterTurns] dikendalikan dari ScanScreen via tombol rotasi (0..3)
/// [flipHorizontal] dikendalikan dari ScanScreen via tombol mirror
Widget buildScannerView(
  ScanController ctrl, {
  int quarterTurns = 0,
  bool flipHorizontal = false,
}) {
  Widget scanner = MobileScanner(
    controller: ctrl.controller,
    onDetect: ctrl.onBarcodeDetect,
    fit: BoxFit.cover,
  );

  if (flipHorizontal) {
    scanner = Transform(
      alignment: Alignment.center,
      transform: Matrix4.diagonal3Values(-1, 1, 1),
      child: scanner,
    );
  }

  return RotatedBox(
    quarterTurns: quarterTurns,
    child: scanner,
  );
}
