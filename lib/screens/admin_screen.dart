// lib/screens/admin_screen.dart

import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../utils/colors.dart';
import '../models/student.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import 'login_screen.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});
  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SC.bgTop,
      body: Row(children: [
        _AdminSidebar(
            activeTab: _tab, onTabChange: (t) => setState(() => _tab = t)),
        Expanded(child: _buildContent()),
      ]),
    );
  }

  Widget _buildContent() {
    switch (_tab) {
      case 0:
        return const _AdminLaporan();
      case 1:
        return const _AdminKelolaPengguna(key: ValueKey('guru'), role: 'Guru');
      case 2:
        return const _AdminKelolaPengguna(
            key: ValueKey('orangtua'), role: 'Orang Tua');
      default:
        return const _AdminLaporan();
    }
  }
}

// ── Sidebar Admin ─────────────────────────────────────────────────────────────

class _AdminSidebar extends StatelessWidget {
  final int activeTab;
  final void Function(int) onTabChange;
  const _AdminSidebar({required this.activeTab, required this.onTabChange});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 230,
      decoration: const BoxDecoration(gradient: SC.sidebarGradient),
      child: Column(children: [
        Container(
          margin: const EdgeInsets.fromLTRB(16, 20, 16, 12),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: Colors.white.withValues(alpha: 0.2), width: 1.5)),
          child: SizedBox(
              height: 70,
              child: Image.asset('assets/images/logo_sora.jpg',
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Center(
                      child: Text('SoRA',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic))))),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 14),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white.withValues(alpha: 0.3))),
          child: Row(children: [
            Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                    color: Colors.white, shape: BoxShape.circle),
                child: const Center(
                    child: Icon(Icons.admin_panel_settings_rounded,
                        color: SC.sidebarBottom, size: 18))),
            const SizedBox(width: 8),
            const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Administrator',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700)),
                  Text('Akses penuh',
                      style: TextStyle(color: Colors.white60, fontSize: 9)),
                ]),
          ]),
        ),
        const SizedBox(height: 12),
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Divider(color: Colors.white.withValues(alpha: 0.15))),
        _AdminMenuItem(
            icon: Icons.bar_chart_rounded,
            label: 'Laporan & Grafik',
            isActive: activeTab == 0,
            onTap: () => onTabChange(0)),
        _AdminMenuItem(
            icon: Icons.person_rounded,
            label: 'Kelola Guru',
            isActive: activeTab == 1,
            onTap: () => onTabChange(1)),
        _AdminMenuItem(
            icon: Icons.family_restroom_rounded,
            label: 'Kelola Orang Tua',
            isActive: activeTab == 2,
            onTap: () => onTabChange(2)),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
          child: GestureDetector(
            onTap: () => _logout(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.withValues(alpha: 0.3))),
              child: Row(children: [
                Icon(Icons.logout_rounded,
                    size: 18, color: Colors.red.shade300),
                const SizedBox(width: 10),
                Text('Keluar',
                    style: TextStyle(
                        color: Colors.red.shade300,
                        fontSize: 13,
                        fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
        ),
        Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text('v1.0.0 Admin',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 10, color: Colors.white.withValues(alpha: 0.3)))),
      ]),
    );
  }

  void _logout(BuildContext context) {
    showDialog(
        context: context,
        builder: (_) => AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              title: const Text('Keluar',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              content: const Text('Keluar dari akun administrator?'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Batal')),
                ElevatedButton(
                  onPressed: () {
                    AuthService.instance.logout();
                    Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                        (_) => false);
                  },
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white),
                  child: const Text('Keluar'),
                ),
              ],
            ));
  }
}

class _AdminMenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  const _AdminMenuItem(
      {required this.icon,
      required this.label,
      required this.isActive,
      required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
              color: isActive
                  ? Colors.white.withValues(alpha: 0.20)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: isActive
                  ? Border.all(color: Colors.white.withValues(alpha: 0.3))
                  : null),
          child: Row(children: [
            Icon(icon,
                size: 19,
                color: isActive
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.65)),
            const SizedBox(width: 10),
            Text(label,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
                    color: isActive
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.8))),
          ]),
        ),
      ),
    );
  }
}

// ── Tab 0: Laporan & Grafik ───────────────────────────────────────────────────

class _AdminLaporan extends StatefulWidget {
  const _AdminLaporan();
  @override
  State<_AdminLaporan> createState() => _AdminLaporanState();
}

class _AdminLaporanState extends State<_AdminLaporan> {
  DateTime _date = DateTime.now();
  String _filterKelas = 'Semua';
  String _filterMapel = 'Semua';
  List<DailyRecord> _records = [];
  bool _loading = true;
  List<double> _kelasHadir = List.filled(6, 0);

  static const _kelasList = [
    'Semua',
    'Kelas 1',
    'Kelas 2',
    'Kelas 3',
    'Kelas 4',
    'Kelas 5',
    'Kelas 6'
  ];
  static const _mapelList = [
    'Matematika',
    'Bahasa Indonesia',
    'Bahasa Inggris',
    'IPAS',
    'Bahasa Sunda',
    'Pancasila',
    'PKPBI',
    'PenjasOr',
    'SBdP'
  ];

  String get _dateKey {
    final d = _date;
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  String get _dateStr => DateFormat('d MMM yyyy').format(_date);

  int get _totalSiswa => _records.fold(0, (s, r) => s + r.records.length);
  int get _totalHadir => _records.fold(
      0, (s, r) => s + r.records.where((st) => st.presensi == 'Hadir').length);
  int get _totalTegur => _records.fold(
      0, (s, r) => s + r.records.fold(0, (x, st) => x + st.tegurCount));
  int get _totalPanggil => _records.fold(
      0, (s, r) => s + r.records.fold(0, (x, st) => x + st.panggilCount));

  @override
  void initState() {
    super.initState();
    _fetchLaporan();
  }

  Future<void> _fetchLaporan() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.instance
          .getLaporanAdmin(
            tanggal: _dateKey,
            kelas: _filterKelas == 'Semua'
                ? null
                : _filterKelas.replaceAll('Kelas ', ''),
            mapel: _filterMapel == 'Semua' ? null : _filterMapel,
          )
          .timeout(const Duration(seconds: 10));

      if (res['status'] == 200) {
        final list =
            (res['data'] as List).map((e) => DailyRecord.fromJson(e)).toList();
        final hadir = List.generate(6, (i) {
          final k = '${i + 1}';
          return list
              .where((r) => r.namaKelas.contains(k))
              .fold(
                  0,
                  (s, r) =>
                      s +
                      r.records.where((st) => st.presensi == 'Hadir').length)
              .toDouble();
        });
        setState(() {
          _records = list;
          _kelasHadir = hadir;
          _loading = false;
        });
      } else {
        setState(() => _loading = false);
      }
    } catch (e) {
      debugPrint('ERROR _fetchLaporan: $e');
      setState(() => _loading = false);
    }
  }

  Future<void> _pickDate() async {
    final p = await showDatePicker(
        context: context,
        initialDate: _date,
        firstDate: DateTime(2024),
        lastDate: DateTime(2027),
        builder: (ctx, child) => Theme(
            data: ThemeData.light().copyWith(
                colorScheme: const ColorScheme.light(
                    primary: SC.sidebarTop, onPrimary: Colors.white)),
            child: child!));
    if (p != null) {
      setState(() => _date = p);
      _fetchLaporan();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Row(children: [
          const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Laporan & Grafik',
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: SC.textDark)),
            Text('SLBN CICENDO — Dashboard Admin',
                style: TextStyle(fontSize: 11, color: SC.textSub)),
          ]),
          const Spacer(),
          _ADd(
              icon: Icons.class_rounded,
              color: SC.panggilBlue,
              value: _filterKelas,
              items: _kelasList,
              onChanged: (v) {
                setState(() => _filterKelas = v!);
                _fetchLaporan();
              }),
          const SizedBox(width: 8),
          _ADd(
              icon: Icons.book_rounded,
              color: SC.sidebarTop,
              value: _filterMapel,
              items: const ['Semua', ..._mapelList],
              onChanged: (v) {
                setState(() => _filterMapel = v!);
                _fetchLaporan();
              }),
          const SizedBox(width: 8),
          GestureDetector(
              onTap: _pickDate,
              child: _ACh(icon: Icons.calendar_today_rounded, label: _dateStr)),
        ]),
      ),
      Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(children: [
                    Row(children: [
                      _AStatCard('Total Siswa', '$_totalSiswa', SC.sidebarTop,
                          Icons.people_rounded),
                      const SizedBox(width: 12),
                      _AStatCard('Total Hadir', '$_totalHadir',
                          SC.presensiGreen, Icons.check_circle_rounded),
                      const SizedBox(width: 12),
                      _AStatCard('Total Tegur', '$_totalTegur', SC.tegurRed,
                          Icons.warning_amber_rounded),
                      const SizedBox(width: 12),
                      _AStatCard('Total Panggil', '$_totalPanggil',
                          SC.panggilBlue, Icons.campaign_rounded),
                    ]),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: SC.shadow()),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Grafik Kehadiran per Kelas',
                                style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: SC.textDark)),
                            Text('Tanggal: $_dateStr',
                                style: const TextStyle(
                                    fontSize: 11, color: SC.textSub)),
                            const SizedBox(height: 16),
                            SizedBox(
                              height: 200,
                              child: BarChart(BarChartData(
                                maxY: 10,
                                barGroups: List.generate(
                                    6,
                                    (i) => BarChartGroupData(
                                          x: i,
                                          barRods: [
                                            BarChartRodData(
                                              toY: _kelasHadir[i] == 0
                                                  ? 0.1
                                                  : _kelasHadir[i],
                                              gradient: const LinearGradient(
                                                  colors: [
                                                    SC.sidebarTop,
                                                    SC.barBlue
                                                  ],
                                                  begin: Alignment.bottomCenter,
                                                  end: Alignment.topCenter),
                                              width: 28,
                                              borderRadius:
                                                  const BorderRadius.vertical(
                                                      top: Radius.circular(6)),
                                            )
                                          ],
                                        )),
                                titlesData: FlTitlesData(
                                  leftTitles: const AxisTitles(
                                      sideTitles: SideTitles(
                                          showTitles: true,
                                          reservedSize: 28,
                                          interval: 2)),
                                  rightTitles: const AxisTitles(
                                      sideTitles:
                                          SideTitles(showTitles: false)),
                                  topTitles: const AxisTitles(
                                      sideTitles:
                                          SideTitles(showTitles: false)),
                                  bottomTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 30,
                                    getTitlesWidget: (v, _) => Padding(
                                        padding: const EdgeInsets.only(top: 6),
                                        child: Text('K${v.toInt() + 1}',
                                            style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: SC.textSub))),
                                  )),
                                ),
                                gridData: FlGridData(
                                    show: true,
                                    drawVerticalLine: false,
                                    getDrawingHorizontalLine: (_) => FlLine(
                                        color:
                                            Colors.grey.withValues(alpha: 0.15),
                                        strokeWidth: 1)),
                                borderData: FlBorderData(show: false),
                                barTouchData: BarTouchData(enabled: true),
                              )),
                            ),
                            const SizedBox(height: 8),
                            const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.circle,
                                      size: 10, color: SC.sidebarTop),
                                  SizedBox(width: 4),
                                  Text('Jumlah Hadir',
                                      style: TextStyle(
                                          fontSize: 11, color: SC.textSub)),
                                ]),
                          ]),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: SC.shadow()),
                      clipBehavior: Clip.hardEdge,
                      child: _records.isEmpty
                          ? SizedBox(
                              height: 200,
                              child: Center(
                                  child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                    Icon(Icons.inbox_rounded,
                                        size: 48, color: Colors.grey.shade300),
                                    const SizedBox(height: 8),
                                    Text('Belum ada data untuk $_dateStr',
                                        style:
                                            const TextStyle(color: SC.textSub)),
                                  ])))
                          : _buildTable(_records),
                    ),
                  ]),
                )),
    ]);
  }

  Widget _buildTable(List<DailyRecord> records) {
    final rows = <_FR2>[];
    for (final r in records) {
      for (final s in r.records) {
        rows.add(_FR2(r.namaKelas, r.mapel, s));
      }
    }
    return Column(children: [
      Container(
        decoration: const BoxDecoration(gradient: SC.sidebarGradient),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: const Row(children: [
          SizedBox(width: 36, child: _ATH('No')),
          Expanded(flex: 2, child: _ATH('Kelas')),
          Expanded(flex: 2, child: _ATH('Mata Pelajaran')),
          Expanded(flex: 3, child: _ATH('Nama Siswa')),
          Expanded(flex: 2, child: _ATH('NIS')),
          Expanded(flex: 2, child: Center(child: _ATH('Presensi'))),
          Expanded(flex: 1, child: Center(child: _ATH('Tegur'))),
          Expanded(flex: 1, child: Center(child: _ATH('Panggil'))),
        ]),
      ),
      ...List.generate(rows.length, (i) {
        final row = rows[i];
        final pc =
            row.record.presensi == 'Hadir' ? SC.presensiGreen : SC.textLight;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
              color: i % 2 == 0 ? Colors.white : const Color(0xFFF7F8FC),
              border: Border(bottom: BorderSide(color: Colors.grey.shade100))),
          child: Row(children: [
            SizedBox(
                width: 36,
                child: Text('${i + 1}',
                    style: const TextStyle(
                        fontSize: 12,
                        color: SC.textSub,
                        fontWeight: FontWeight.w600))),
            Expanded(
                flex: 2,
                child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                        color: SC.sidebarTop.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(6)),
                    child: Text(row.kelas,
                        style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: SC.sidebarTop)))),
            Expanded(
                flex: 2,
                child: Text(row.mapel,
                    style: const TextStyle(fontSize: 12, color: SC.textSub))),
            Expanded(
                flex: 3,
                child: Text(row.record.nama,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: SC.textDark))),
            Expanded(
                flex: 2,
                child: Text(row.record.nis,
                    style: const TextStyle(
                        fontSize: 12,
                        color: SC.textSub,
                        fontFamily: 'monospace'))),
            Expanded(
                flex: 2,
                child: Center(
                    child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                            color: pc.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20)),
                        child: Text(row.record.presensi,
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: pc))))),
            Expanded(
                flex: 1,
                child: Center(
                    child: Text(
                        row.record.tegurCount > 0
                            ? '${row.record.tegurCount}x'
                            : '-',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: row.record.tegurCount > 0
                                ? SC.tegurRed
                                : Colors.grey.shade300)))),
            Expanded(
                flex: 1,
                child: Center(
                    child: Text(
                        row.record.panggilCount > 0
                            ? '${row.record.panggilCount}x'
                            : '-',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: row.record.panggilCount > 0
                                ? SC.panggilBlue
                                : Colors.grey.shade300)))),
          ]),
        );
      }),
    ]);
  }
}

class _FR2 {
  final String kelas, mapel;
  final StudentRecord record;
  _FR2(this.kelas, this.mapel, this.record);
}

// ── Tab 1 & 2: Kelola Pengguna ────────────────────────────────────────────────

class _AdminKelolaPengguna extends StatefulWidget {
  final String role;
  const _AdminKelolaPengguna({super.key, required this.role});
  @override
  State<_AdminKelolaPengguna> createState() => _AdminKelolaPenggunaState();
}

class _AdminKelolaPenggunaState extends State<_AdminKelolaPengguna> {
  List<Map<String, dynamic>> _data = [];
  bool _loading = true;

  bool get _isGuru => widget.role == 'Guru';

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() => _loading = true);
    try {
      final res = _isGuru
          ? await ApiService.instance.getAllGuru()
          : await ApiService.instance.getAllOrangTua();
      if (res['status'] == 200) {
        setState(() {
          _data = List<Map<String, dynamic>>.from(res['data']);
          _loading = false;
        });
      } else {
        setState(() => _loading = false);
      }
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Row(children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Kelola ${widget.role}',
                style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: SC.textDark)),
            Text('Total: ${_data.length} akun',
                style: const TextStyle(fontSize: 11, color: SC.textSub)),
          ]),
          const Spacer(),
          ElevatedButton.icon(
            onPressed: () => _showAddDialog(context),
            icon: const Icon(Icons.add_rounded, size: 16),
            label: Text('Tambah ${widget.role}'),
            style: ElevatedButton.styleFrom(
                backgroundColor: SC.sidebarTop,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
          ),
        ]),
      ),
      Expanded(
          child: Padding(
        padding: const EdgeInsets.all(20),
        child: Container(
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: SC.shadow()),
          clipBehavior: Clip.hardEdge,
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : Column(children: [
                  // Header tabel
                  Container(
                    decoration:
                        const BoxDecoration(gradient: SC.sidebarGradient),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    child: Row(children: [
                      const SizedBox(width: 40, child: _ATH('No')),
                      if (_isGuru) ...[
                        const Expanded(
                            flex: 4, child: _ATH('NIP + Kode Kelas')),
                        const Expanded(flex: 3, child: _ATH('Nama')),
                      ] else ...[
                        const Expanded(flex: 2, child: _ATH('NIS')),
                        const Expanded(flex: 3, child: _ATH('Nama')),
                      ],
                      const Expanded(flex: 2, child: _ATH('Password')),
                      const SizedBox(
                          width: 100, child: Center(child: _ATH('Aksi'))),
                    ]),
                  ),
                  Expanded(
                      child: _data.isEmpty
                          ? Center(
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                  Icon(Icons.inbox_rounded,
                                      size: 48, color: Colors.grey.shade300),
                                  const SizedBox(height: 8),
                                  Text('Belum ada data ${widget.role}',
                                      style:
                                          const TextStyle(color: SC.textSub)),
                                ]))
                          : ListView.builder(
                              itemCount: _data.length,
                              itemBuilder: (_, i) {
                                final item = _data[i];
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 10),
                                  decoration: BoxDecoration(
                                      color: i % 2 == 0
                                          ? Colors.white
                                          : const Color(0xFFF7F8FC),
                                      border: Border(
                                          bottom: BorderSide(
                                              color: Colors.grey.shade100))),
                                  child: Row(children: [
                                    SizedBox(
                                        width: 40,
                                        child: Text('${i + 1}',
                                            style: const TextStyle(
                                                fontSize: 12,
                                                color: SC.textSub,
                                                fontWeight: FontWeight.w600))),
                                    if (_isGuru) ...[
                                      Expanded(
                                          flex: 4,
                                          child: Text(
                                              '${item['nip'] ?? '-'}${item['kode_kelas'] ?? ''}',
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  color: SC.textDark,
                                                  fontFamily: 'monospace'))),
                                      Expanded(
                                          flex: 3,
                                          child: Text(item['nama'] ?? '-',
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  color: SC.textDark))),
                                    ] else ...[
                                      Expanded(
                                          flex: 2,
                                          child: Text(item['nis'] ?? '-',
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  color: SC.textDark,
                                                  fontFamily: 'monospace'))),
                                      Expanded(
                                          flex: 3,
                                          child: Text(item['nama'] ?? '-',
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  color: SC.textDark))),
                                    ],
                                    Expanded(
                                        flex: 2,
                                        child: Text(
                                            item['password'] ?? '••••••',
                                            style: const TextStyle(
                                                fontSize: 12,
                                                color: SC.textSub,
                                                fontFamily: 'monospace'))),
                                    SizedBox(
                                        width: 100,
                                        child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              _iconBtn(
                                                  Icons.edit_rounded,
                                                  SC.sidebarTop,
                                                  () => _showEditDialog(
                                                      context, item)),
                                              const SizedBox(width: 6),
                                              _iconBtn(
                                                  Icons.delete_rounded,
                                                  SC.tegurRed,
                                                  () => _confirmDelete(
                                                      context,
                                                      item['id'].toString(),
                                                      item['nama'] ?? '')),
                                            ])),
                                  ]),
                                );
                              },
                            )),
                ]),
        ),
      )),
    ]);
  }

  Widget _iconBtn(IconData icon, Color color, VoidCallback onTap) =>
      GestureDetector(
          onTap: onTap,
          child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8)),
              child: Icon(icon, size: 16, color: color)));

  void _showAddDialog(BuildContext context) {
    final nipCtrl = TextEditingController();
    final kodeKelasCtrl = TextEditingController();
    final nisCtrl = TextEditingController();
    final namaCtrl = TextEditingController();
    final passCtrl = TextEditingController();

    showDialog(
        context: context,
        builder: (_) => AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              title: Text('Tambah ${widget.role}',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              content: Column(mainAxisSize: MainAxisSize.min, children: [
                if (_isGuru) ...[
                  _inputField(nipCtrl, 'NIP'),
                  const SizedBox(height: 10),
                  _inputField(kodeKelasCtrl, 'Kode Kelas'),
                ] else ...[
                  _inputField(nisCtrl, 'NIS'),
                ],
                const SizedBox(height: 10),
                _inputField(namaCtrl, 'Nama'),
                const SizedBox(height: 10),
                _inputField(passCtrl, 'Password'),
              ]),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Batal')),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    if (_isGuru) {
                      await ApiService.instance.tambahGuru(
                        nip: nipCtrl.text.trim(),
                        nama: namaCtrl.text.trim(),
                        password: passCtrl.text.trim(),
                        kelas: int.tryParse(kodeKelasCtrl.text.trim()) ?? 0,
                        kodeKelas: kodeKelasCtrl.text.trim(),
                      );
                    } else {
                      await ApiService.instance.tambahOrangTua(
                        nis: nisCtrl.text.trim(),
                        nama: namaCtrl.text.trim(),
                        password: passCtrl.text.trim(),
                      );
                    }
                    _fetchData();
                  },
                  style: ElevatedButton.styleFrom(
                      backgroundColor: SC.sidebarTop,
                      foregroundColor: Colors.white),
                  child: const Text('Simpan'),
                ),
              ],
            ));
  }

  void _showEditDialog(BuildContext context, Map<String, dynamic> item) {
    final nipCtrl = TextEditingController(text: item['nip'] ?? '');
    final kodeKelasCtrl = TextEditingController(text: item['kode_kelas'] ?? '');
    final nisCtrl = TextEditingController(text: item['nis'] ?? '');
    final namaCtrl = TextEditingController(text: item['nama'] ?? '');
    final passCtrl = TextEditingController();

    showDialog(
        context: context,
        builder: (_) => AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              title: Text('Edit ${widget.role}',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              content: Column(mainAxisSize: MainAxisSize.min, children: [
                if (_isGuru) ...[
                  _inputField(nipCtrl, 'NIP'),
                  const SizedBox(height: 10),
                  _inputField(kodeKelasCtrl, 'Kode Kelas'),
                ] else ...[
                  _inputField(nisCtrl, 'NIS'),
                ],
                const SizedBox(height: 10),
                _inputField(namaCtrl, 'Nama'),
                const SizedBox(height: 10),
                _inputField(
                    passCtrl, 'Password baru (kosongkan jika tidak diubah)'),
              ]),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Batal')),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    final id = item['id'].toString();
                    if (_isGuru) {
                      await ApiService.instance.editGuru(
                          id: id,
                          nip: nipCtrl.text.trim(),
                          kodeKelas: kodeKelasCtrl.text.trim(),
                          nama: namaCtrl.text.trim(),
                          password: passCtrl.text.trim());
                    } else {
                      await ApiService.instance.editOrangTua(
                          id: id,
                          nama: namaCtrl.text.trim(),
                          password: passCtrl.text.trim());
                    }
                    _fetchData();
                  },
                  style: ElevatedButton.styleFrom(
                      backgroundColor: SC.sidebarTop,
                      foregroundColor: Colors.white),
                  child: const Text('Simpan'),
                ),
              ],
            ));
  }

  void _confirmDelete(BuildContext context, String id, String nama) {
    showDialog(
        context: context,
        builder: (_) => AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              title: const Text('Hapus Akun',
                  style: TextStyle(
                      fontWeight: FontWeight.w800, color: SC.tegurRed)),
              content: Text(
                  'Hapus akun "$nama"? Tindakan ini tidak dapat dibatalkan.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Batal')),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    if (_isGuru) {
                      await ApiService.instance.hapusGuru(id);
                    } else {
                      await ApiService.instance.hapusOrangTua(id);
                    }
                    _fetchData();
                  },
                  style: ElevatedButton.styleFrom(
                      backgroundColor: SC.tegurRed,
                      foregroundColor: Colors.white),
                  child: const Text('Hapus'),
                ),
              ],
            ));
  }

  Widget _inputField(TextEditingController ctrl, String hint) => Container(
      height: 44,
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: SC.sidebarBorder)),
      child: TextField(
          controller: ctrl,
          style: const TextStyle(fontSize: 13, color: SC.textDark),
          decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(fontSize: 12, color: SC.textLight),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              isDense: true)));
}

// ── Shared widgets ────────────────────────────────────────────────────────────

class _ATH extends StatelessWidget {
  final String text;
  const _ATH(this.text);
  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(
          color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700));
}

class _AStatCard extends StatelessWidget {
  final String label, value;
  final Color color;
  final IconData icon;
  const _AStatCard(this.label, this.value, this.color, this.icon);
  @override
  Widget build(BuildContext context) => Expanded(
          child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.2)),
            boxShadow: SC.shadow()),
        child: Row(children: [
          Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: color, size: 20)),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value,
                style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w900, color: color)),
            Text(label,
                style: const TextStyle(fontSize: 10, color: SC.textSub)),
          ]),
        ]),
      ));
}

class _ADd extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final List<String> items;
  final void Function(String?) onChanged;
  const _ADd(
      {required this.icon,
      required this.color,
      required this.value,
      required this.items,
      required this.onChanged});
  @override
  Widget build(BuildContext context) => Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: color.withValues(alpha: 0.4)),
            borderRadius: BorderRadius.circular(8)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          DropdownButtonHideUnderline(
              child: DropdownButton<String>(
            value: value,
            icon: const Icon(Icons.keyboard_arrow_down_rounded,
                size: 16, color: SC.textSub),
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600, color: SC.textDark),
            borderRadius: BorderRadius.circular(10),
            items: items
                .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                .toList(),
            onChanged: onChanged,
          )),
        ]),
      );
}

class _ACh extends StatelessWidget {
  final IconData icon;
  final String label;
  const _ACh({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) => Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: SC.sidebarBorder),
            borderRadius: BorderRadius.circular(8)),
        child: Row(children: [
          Icon(icon, size: 14, color: SC.sidebarTop),
          const SizedBox(width: 6),
          Text(label,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: SC.textDark)),
          const SizedBox(width: 3),
          const Icon(Icons.keyboard_arrow_down_rounded,
              size: 14, color: SC.textLight),
        ]),
      );
}
