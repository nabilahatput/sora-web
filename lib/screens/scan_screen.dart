// lib/screens/scan_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../components/sidebar.dart';
import 'home_screen.dart';
import 'report_screen.dart';
import 'settings_popup.dart';
import 'detail_screen.dart';
import '../services/auth_service.dart';

import 'scan_screen_stub.dart'
    if (dart.library.html) 'scan_screen_web.dart'
    if (dart.library.io) 'scan_screen_mobile.dart' as platform;

const _allKelasList = [
  'Kelas 1',
  'Kelas 2',
  'Kelas 3',
  'Kelas 4',
  'Kelas 5',
  'Kelas 6',
];

class ScanScreen extends StatefulWidget {
  final String? namaKelas;
  const ScanScreen({super.key, this.namaKelas});
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  bool _sudahKirim = false;
  late final platform.ScanController _scanController;

  int _quarterTurns = 0;
  bool _flipHorizontal = false;

  @override
  void initState() {
    super.initState();
    _scanController = platform.ScanController(
      onDetected: (String result) {
        if (!_sudahKirim) {
          setState(() => _sudahKirim = true);
          _kirimKeBackend(result);
        }
      },
    );
    _scanController.init();
  }

  @override
  void dispose() {
    _scanController.dispose();
    super.dispose();
  }

  void _rotateCamera() =>
      setState(() => _quarterTurns = (_quarterTurns + 1) % 4);
  void _toggleMirror() => setState(() => _flipHorizontal = !_flipHorizontal);

  String get _rotasiLabel {
    switch (_quarterTurns) {
      case 1:
        return '90°';
      case 2:
        return '180°';
      case 3:
        return '270°';
      default:
        return '0°';
    }
  }

  Future<void> _kirimKeBackend(String ipAddress) async {
    try {
      final response = await http.post(
        Uri.parse(
            'https://sora-backend-production-8340.up.railway.app/api/admin/device/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'ip_address': ipAddress}),
      );
      final data = jsonDecode(response.body);
      if (!mounted) return;
      final device = data['device'];
      if (device != null && device['is_registered'] == 1) {
        _showInfoSiswa(device, ipAddress);
      } else {
        _showFormTambah(ipAddress, device['id']);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal konek ke server: $e')),
      );
      setState(() => _sudahKirim = false);
      _scanController.resetDetection();
    }
  }

  void _showInfoSiswa(Map device, String ipAddress) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(children: [
          Icon(Icons.check_circle, color: Colors.green),
          SizedBox(width: 8),
          Text('Perangkat Terdaftar'),
        ]),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('IP Terdeteksi: $ipAddress',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Device ID: ${device['id']}'),
            const Text('Status: Sudah terdaftar'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() => _sudahKirim = false);
              _scanController.resetDetection();
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showFormTambah(String ipAddress, int deviceId) {
    final namaCtrl = TextEditingController();
    final nisCtrl = TextEditingController();
    final kelasCtrl = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('IP Terdeteksi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8)),
              child: Row(children: [
                const Icon(Icons.router, color: Colors.blue),
                const SizedBox(width: 8),
                Text('IP: $ipAddress',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, color: Colors.blue)),
              ]),
            ),
            const SizedBox(height: 16),
            const Text('Masukkan Identitas Siswa',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            const SizedBox(height: 8),
            TextField(
              controller: namaCtrl,
              decoration: InputDecoration(
                labelText: 'Nama Siswa',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: nisCtrl,
              decoration: InputDecoration(
                labelText: 'NIS',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: kelasCtrl,
              decoration: InputDecoration(
                labelText: 'Kelas',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() => _sudahKirim = false);
              _scanController.resetDetection();
            },
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () async {
              if (namaCtrl.text.isEmpty ||
                  nisCtrl.text.isEmpty ||
                  kelasCtrl.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Semua field wajib diisi!')),
                );
                return;
              }
              final res = await http.post(
                Uri.parse(
                    'https://sora-backend-production-8340.up.railway.app/api/admin/device/tambah-siswa'),
                headers: {'Content-Type': 'application/json'},
                body: jsonEncode({
                  'device_id': deviceId,
                  'nama': namaCtrl.text,
                  'nis': nisCtrl.text,
                  'kelas': kelasCtrl.text,
                }),
              );
              if (!mounted) return;
              final result = jsonDecode(res.body);
              Navigator.pop(context);
              setState(() => _sudahKirim = false);
              _scanController.resetDetection();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(result['success'] == true
                      ? 'Siswa berhasil didaftarkan!'
                      : result['message'] ?? 'Gagal mendaftarkan siswa'),
                  backgroundColor:
                      result['success'] == true ? Colors.green : Colors.red,
                ),
              );
            },
            child: const Text('Tambahkan Identitas'),
          ),
        ],
      ),
    );
  }

  // ── FIX #1: SoraPage.kelas TIDAK BOLEH navigasi. Klik "Kelas" di sidebar
  // sudah otomatis expand/collapse submenu mapel duluan (logic ini ada di
  // dalam sidebar.dart sendiri, bukan di sini). Kalau di sini kita langsung
  // pindah halaman, ScanScreen (dan sidebar-nya) keburu di-dispose sebelum
  // submenu sempat kelihatan/diklik — makanya kemarin kelihatan "gak bisa
  // dibuka sama sekali".
  void _onNav(SoraPage page) {
    switch (page) {
      case SoraPage.beranda:
        Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const HomeScreen()),
            (_) => false);
        break;
      case SoraPage.kelas:
        // sengaja dikosongkan — biarkan submenu expand di tempat
        break;
      case SoraPage.laporan:
        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (_) => const ReportScreen()));
        break;
      case SoraPage.pindai:
        // sudah di halaman ini
        break;
      case SoraPage.tentang:
        showDialog(context: context, builder: (_) => const SettingsPopup());
        break;
    }
  }

  // ── FIX #2: sebelumnya onMapelSelect tidak dikasih ke SoraSidebar sama
// FIX #2: entah ScanScreen tau kelasnya (dibuka dari DetailScreen) atau
  // tidak (dibuka dari Beranda), klik mapel di sidebar SELALU langsung ke
  // DetailScreen yang benar — tidak pernah lewat Beranda dulu.
  void _onMapelSelect(String mapel) {
    final kelas = widget.namaKelas ?? _fallbackKelas();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DetailScreen(
          key: ValueKey('$kelas-$mapel'),
          namaKelas: kelas,
          initialMapel: mapel,
        ),
      ),
    );
  }

  String _fallbackKelas() {
    final user = AuthService.instance.currentUser;
    if (user == null || user.kelasAkses == null) return _allKelasList.first;
    return _allKelasList.firstWhere(
      (k) => user.canAccessKelas(k),
      orElse: () => _allKelasList.first,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(children: [
        SoraSidebar(
          activePage: SoraPage.pindai,
          activeKelas: widget.namaKelas,
          onNav: _onNav,
          onMapelSelect: _onMapelSelect, // ← ditambahkan
          onBack: () => Navigator.pop(context),
        ),
        Expanded(
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF3B82F6),
                  Color(0xFF2D3E8B),
                  Color(0xFF1E3A8A)
                ],
              ),
            ),
            child: Stack(children: [
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: SizedBox(
                        width: 280,
                        height: 280,
                        child: Stack(children: [
                          platform.buildScannerView(
                            _scanController,
                            quarterTurns: _quarterTurns,
                            flipHorizontal: _flipHorizontal,
                          ),
                          const _CornerOverlay(),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _CameraControlButton(
                          icon: Icons.rotate_90_degrees_cw_outlined,
                          label: 'Rotasi $_rotasiLabel',
                          onTap: _rotateCamera,
                        ),
                        const SizedBox(width: 12),
                        _CameraControlButton(
                          icon: _flipHorizontal
                              ? Icons.flip
                              : Icons.flip_outlined,
                          label: _flipHorizontal ? 'Mirror: ON' : 'Mirror: OFF',
                          onTap: _toggleMirror,
                          active: _flipHorizontal,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_sudahKirim)
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 40),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.4)),
                        ),
                        child: const Column(children: [
                          Icon(Icons.qr_code_scanner_rounded,
                              color: Colors.greenAccent, size: 28),
                          SizedBox(height: 6),
                          Text('QR Terdeteksi, memproses...',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14)),
                        ]),
                      ),
                  ],
                ),
              ),
              Positioned(
                bottom: 40,
                left: 0,
                right: 0,
                child: Center(
                  child: GestureDetector(
                    onTap: _sudahKirim
                        ? () {
                            setState(() => _sudahKirim = false);
                            _scanController.resetDetection();
                          }
                        : null,
                    child: Container(
                      height: 52,
                      constraints: const BoxConstraints(maxWidth: 360),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.5),
                            width: 1.5),
                      ),
                      child: Center(
                        child: Text(
                          _sudahKirim
                              ? 'Scan Lagi'
                              : 'Arahkan kamera ke QR Code',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _CameraControlButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  const _CameraControlButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active
              ? Colors.white.withValues(alpha: 0.30)
              : Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active
                ? Colors.white.withValues(alpha: 0.80)
                : Colors.white.withValues(alpha: 0.40),
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 6),
            Text(label,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _CornerOverlay extends StatelessWidget {
  const _CornerOverlay();
  @override
  Widget build(BuildContext context) {
    return const Stack(children: [
      Positioned(top: 0, left: 0, child: _Corner(true, true)),
      Positioned(top: 0, right: 0, child: _Corner(true, false)),
      Positioned(bottom: 0, left: 0, child: _Corner(false, true)),
      Positioned(bottom: 0, right: 0, child: _Corner(false, false)),
    ]);
  }
}

class _Corner extends StatelessWidget {
  final bool top, left;
  const _Corner(this.top, this.left);
  @override
  Widget build(BuildContext context) => SizedBox(
      width: 36,
      height: 36,
      child: CustomPaint(painter: _CornerPainter(top, left)));
}

class _CornerPainter extends CustomPainter {
  final bool top, left;
  _CornerPainter(this.top, this.left);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final x1 = left ? 0.0 : size.width;
    final y1 = top ? 0.0 : size.height;
    canvas.drawLine(Offset(x1, y1), Offset(left ? size.width : 0.0, y1), p);
    canvas.drawLine(Offset(x1, y1), Offset(x1, top ? size.height : 0.0), p);
  }

  @override
  bool shouldRepaint(_) => false;
}
