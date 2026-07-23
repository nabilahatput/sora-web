// lib/screens/scan_screen_stub.dart
import 'package:flutter/material.dart';

class ScanController {
  final void Function(String) onDetected;
  ScanController({required this.onDetected});
  void init() {}
  void resetDetection() {}
  void dispose() {}
}

Widget buildScannerView(
  ScanController controller, {
  int quarterTurns = 0,
  bool flipHorizontal = false,
}) {
  return const SizedBox.shrink();
}
