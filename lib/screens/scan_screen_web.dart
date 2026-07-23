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
  web.HTMLDivElement? _container;
  Timer? _scanTimer;

  late final String viewType;
  bool _disposed = false;

  static int _instanceCounter = 0;

  ScanController({required this.onDetected})
      : viewType = 'qr-scanner-${_instanceCounter++}';

  void init() {
    ui_web.platformViewRegistry.registerViewFactory(viewType, (int viewId) {
      final div = web.document.createElement('div') as web.HTMLDivElement;
      div.id = 'qr-scanner-container-$viewId';
      div.style.width = '100%';
      div.style.height = '100%';
      _container = div;

      final video = web.document.createElement('video') as web.HTMLVideoElement;
      video.style.width = '100%';
      video.style.height = '100%';
      video.style.objectFit = 'cover';
      video.style.transform = 'scaleX(1)';
      video.autoplay = true;
      div.appendChild(video);

      web.window.navigator.mediaDevices
          .getUserMedia(web.MediaStreamConstraints(video: true.toJS))
          .toDart
          .then((stream) {
        if (_disposed) {
          final tracks = stream.getTracks().toDart;
          for (final track in tracks) {
            track.stop();
          }
          return;
        }
        video.srcObject = stream;
        _stream = stream;
        _video = video;
        _startScanning();
      });

      return div;
    });
  }

  void _startScanning() {
    _scanTimer =
        Timer.periodic(const Duration(milliseconds: 500), (_) => _scanFrame());
  }

  void _scanFrame() {
    if (_video == null || _disposed) return;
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

  // ← ditambahkan: web tidak perlu guard/reset khusus (guard dipegang
  // di level UI lewat _sudahKirim di scan_screen.dart), tapi method ini
  // wajib ada biar API konsisten dengan versi mobile & tidak error compile.
  void resetDetection() {}

  void dispose() {
    _disposed = true;
    _scanTimer?.cancel();
    _scanTimer = null;

    if (_stream != null) {
      final tracks = _stream!.getTracks().toDart;
      for (final track in tracks) {
        track.stop();
      }
      _stream = null;
    }

    _video?.remove();
    _video = null;

    _container?.remove();
    _container = null;
  }
}

Widget buildScannerView(
  ScanController controller, {
  int quarterTurns = 0,
  bool flipHorizontal = false,
}) {
  Widget view = HtmlElementView(viewType: controller.viewType);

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
