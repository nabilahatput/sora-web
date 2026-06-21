// lib/screens/scan_screen_web.dart
import 'dart:async';
import 'dart:ui_web' as ui_web;
import 'dart:js_interop';
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

@JS('window._scanQR')
external String? _scanQR(JSObject imageData, int width, int height);

class ScanController {
  final void Function(String) onDetected;
  web.MediaStream? _stream;
  web.HTMLVideoElement? _video;
  Timer? _scanTimer;
  static bool _registered = false;

  ScanController({required this.onDetected});

  void init() {
    if (!_registered) {
      _registered = true;
      ui_web.platformViewRegistry.registerViewFactory('qr-scanner',
          (int viewId) {
        final div = web.document.createElement('div') as web.HTMLDivElement;
        div.id = 'qr-scanner-container';
        div.style.width = '100%';
        div.style.height = '100%';

        final video =
            web.document.createElement('video') as web.HTMLVideoElement;
        video.style.width = '100%';
        video.style.height = '100%';
        video.style.objectFit = 'cover';
        video.style.transform = 'scaleX(1)'; // pastikan tidak mirror
        video.autoplay = true;
        div.appendChild(video);

        web.window.navigator.mediaDevices
            .getUserMedia(web.MediaStreamConstraints(video: true.toJS))
            .toDart
            .then((stream) {
          video.srcObject = stream;
          _stream = stream;
          _video = video;
          _startScanning();
        });

        return div;
      });
    }
  }

  void _startScanning() {
    _scanTimer =
        Timer.periodic(const Duration(milliseconds: 500), (_) => _scanFrame());
  }

  void _scanFrame() {
    if (_video == null) return;
    final video = _video!;
    if (video.readyState < 2) return;
    final w = video.videoWidth;
    final h = video.videoHeight;
    if (w == 0 || h == 0) return;

    final canvas =
        web.document.createElement('canvas') as web.HTMLCanvasElement;
    canvas.width = w;
    canvas.height = h;
    final ctx = canvas.getContext('2d') as web.CanvasRenderingContext2D;
    ctx.drawImage(video, 0, 0);
    final imageData = ctx.getImageData(0, 0, w, h);

    try {
      final result = _scanQR(imageData as JSObject, w, h);
      if (result != null && result.isNotEmpty) {
        onDetected(result);
      }
    } catch (_) {}
  }

  void dispose() {
    _scanTimer?.cancel();
    if (_stream != null) {
      final tracks = _stream!.getTracks().toDart;
      for (final track in tracks) {
        track.stop();
      }
      _stream = null;
    }
  }
}

// ← INI YANG BERUBAH: tambah parameter quarterTurns dan flipHorizontal
Widget buildScannerView(
  ScanController controller, {
  int quarterTurns = 0,
  bool flipHorizontal = false,
}) {
  Widget view = const HtmlElementView(viewType: 'qr-scanner');

  if (flipHorizontal) {
    view = Transform(
      alignment: Alignment.center,
      transform: Matrix4.diagonal3Values(-1, 1, 1),
      child: view,
    );
  }

  return RotatedBox(
    quarterTurns: quarterTurns,
    child: view,
  );
}
