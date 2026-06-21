import 'dart:async';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../utils/colors.dart';
import '../components/sidebar.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import 'detail_screen.dart';
import 'report_screen.dart';
import 'scan_screen.dart';
import 'settings_popup.dart';

const _allKelas = [
  'Kelas 1',
  'Kelas 2',
  'Kelas 3',
  'Kelas 4',
  'Kelas 5',
  'Kelas 6',
];

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<String> get _kelasList {
    final user = AuthService.instance.currentUser;
    final all = _allKelas.toList();
    if (user == null || user.kelasAkses == null) return all;
    return all.where((k) => user.canAccessKelas(k)).toList();
  }

  void _navigate(SoraPage page) {
    switch (page) {
      case SoraPage.laporan:
        Navigator.push(
            context, MaterialPageRoute(builder: (_) => const ReportScreen()));
        break;
      case SoraPage.pindai:
        Navigator.push(
            context, MaterialPageRoute(builder: (_) => const ScanScreen()));
        break;
      case SoraPage.tentang:
        showDialog(context: context, builder: (_) => const SettingsPopup());
        break;
      default:
        break;
    }
  }

  void _openKelas(String kelas) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DetailScreen(namaKelas: kelas)),
    ).then((_) => setState(() {}));
  }

  void _openMapel(String mapel) {
    // Klik mapel di sidebar -> buka DetailScreen untuk kelas yang sedang
    // diakses guru ini + mapel yang dipilih.
    final namaKelas = _kelasList.isNotEmpty ? _kelasList.first : 'Kelas 1';
    Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) =>
              DetailScreen(namaKelas: namaKelas, initialMapel: mapel)),
    ).then((_) => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    final kelasList = _kelasList;
    return Scaffold(
      backgroundColor: SC.bgTop,
      body: Row(children: [
        SoraSidebar(
            activePage: SoraPage.beranda,
            onNav: _navigate,
            onMapelSelect: _openMapel),
        Expanded(
          child: Container(
            decoration: const BoxDecoration(gradient: SC.mainBg),
            child: Column(children: [
              _HomeHeader(),
              Expanded(
                child: kelasList.length == 1
                    ? _SingleKelasDashboard(
                        key: UniqueKey(),
                        namaKelas: kelasList.first,
                        onTap: () => _openKelas(kelasList.first))
                    : Padding(
                        padding: const EdgeInsets.fromLTRB(36, 0, 36, 28),
                        child: GridView.builder(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 24,
                            mainAxisSpacing: 24,
                            childAspectRatio: 0.75,
                          ),
                          itemCount: kelasList.length,
                          itemBuilder: (_, i) => _KelasCard(
                            namaKelas: kelasList[i],
                            onTap: () => _openKelas(kelasList[i]),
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

// ── Dashboard 1 kelas ─────────────────────────────────────────────────────────

class _SingleKelasDashboard extends StatefulWidget {
  final String namaKelas;
  final VoidCallback onTap;
  const _SingleKelasDashboard(
      {super.key, required this.namaKelas, required this.onTap});
  @override
  State<_SingleKelasDashboard> createState() => _SingleKelasDashboardState();
}

class _SingleKelasDashboardState extends State<_SingleKelasDashboard> {
  int _hadir = 0, _tidakHadir = 0, _tegur = 0, _panggil = 0, _totalSiswa = 0;
  List<_SiswaData> _perSiswa = [];
  bool _loading = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _fetchData();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) _fetchData();
    });
  }

  @override
  void didUpdateWidget(_SingleKelasDashboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _fetchData();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _fetchData() async {
    setState(() => _loading = true);
    try {
      final now = DateTime.now();
      final todayKey =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final kelasNum = widget.namaKelas.replaceAll('Kelas ', '').trim();

      final siswaRes = await ApiService.instance.getSiswa(kelas: kelasNum);
      final List siswaList = siswaRes['status'] == 200 ? siswaRes['data'] : [];
      _totalSiswa = siswaList.length;

      final chartRes =
          await ApiService.instance.getChartGeneral(kelas: kelasNum);
      if (chartRes['status'] == 200) {
        final data = chartRes['data'];
        _tegur = data['tegur'] ?? 0;
        _panggil = data['panggil'] ?? 0;
      }

      final laporanRes = await ApiService.instance.getLaporan(
        tanggal: todayKey,
        kelas: kelasNum,
      );
      if (laporanRes['status'] == 200) {
        final List laporan = laporanRes['data'];
        final hadirSet = <int>{};
        final Map<String, _SiswaData> perSiswa = {};

        for (final group in laporan) {
          final List records = group['records'];
          for (final item in records) {
            final siswaId = item['id'];
            final nama = item['nama'] ?? '';

            if (item['presensi'] == 'Hadir') hadirSet.add(siswaId);

            perSiswa.putIfAbsent(nama, () => _SiswaData(nama, 0, 0));
            perSiswa[nama]!.tegur += (item['tegurCount'] ?? 0) as int;
            perSiswa[nama]!.panggil += (item['panggilCount'] ?? 0) as int;
          }
        }

        _hadir = hadirSet.length;
        _tidakHadir = _totalSiswa - _hadir;
        _perSiswa = perSiswa.values.toList();
      }
    } catch (e) {
      debugPrint('ERROR home: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final d = _DashData(
      hadir: _hadir,
      tidakHadir: _tidakHadir,
      tegur: _tegur,
      panggil: _panggil,
      totalSiswa: _totalSiswa,
      perSiswa: _perSiswa,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(32, 8, 32, 28),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          _BigStatCard('Hadir', '${d.hadir}', SC.presensiGreen),
          const SizedBox(width: 16),
          _BigStatCard('Tidak Hadir', '${d.tidakHadir}', SC.tegurRed),
          const SizedBox(width: 16),
          _BigStatCard('Panggil', '${d.panggil}', SC.panggilBlue),
          const SizedBox(width: 16),
          _BigStatCard('Tegur', '${d.tegur}', SC.panggilBlue),
        ]),
        const SizedBox(height: 20),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: SC.shadow(),
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Hadir vs Tidak Hadir',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E3A8A))),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 220,
                      child: d.hadir == 0 && d.tidakHadir == 0
                          ? const Center(
                              child: Text('Belum ada data presensi',
                                  style: TextStyle(color: SC.textSub)))
                          : PieChart(PieChartData(
                              sectionsSpace: 3,
                              centerSpaceRadius: 60,
                              sections: [
                                PieChartSectionData(
                                  value: d.hadir.toDouble(),
                                  color: SC.presensiGreen,
                                  title: '',
                                  radius: 50,
                                ),
                                PieChartSectionData(
                                  value: d.tidakHadir == 0
                                      ? 0.001
                                      : d.tidakHadir.toDouble(),
                                  color: SC.tegurRed,
                                  title: '',
                                  radius: 48,
                                ),
                              ],
                            )),
                    ),
                    const SizedBox(height: 16),
                    Row(children: [
                      _Legend(SC.presensiGreen, 'Hadir', '${d.hadir}'),
                      const SizedBox(width: 24),
                      _Legend(SC.tegurRed, 'Tidak Hadir', '${d.tidakHadir}'),
                    ]),
                  ]),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            flex: 2,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: SC.shadow(),
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Tegur & Panggil',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E3A8A))),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 260,
                      child: d.perSiswa
                              .every((s) => s.tegur == 0 && s.panggil == 0)
                          ? const Center(
                              child: Text('Belum ada data tegur/panggil',
                                  style: TextStyle(color: SC.textSub)))
                          : _SiswaBarChart(data: d.perSiswa),
                    ),
                    const SizedBox(height: 12),
                    const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _Legend(SC.panggilBlue, 'Panggil', ''),
                          SizedBox(width: 24),
                          _Legend(SC.tegurRed, 'Tegur', ''),
                        ]),
                  ]),
            ),
          ),
        ]),
        const SizedBox(height: 20),
        GestureDetector(
          onTap: widget.onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              gradient: SC.sidebarGradient,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.class_rounded, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Text('Buka Kelas',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700)),
                ]),
          ),
        ),
      ]),
    );
  }
}

// ── Model data dashboard ──────────────────────────────────────────────────────

class _DashData {
  final int hadir, tidakHadir, tegur, panggil, totalSiswa;
  final List<_SiswaData> perSiswa;
  const _DashData({
    required this.hadir,
    required this.tidakHadir,
    required this.tegur,
    required this.panggil,
    required this.totalSiswa,
    required this.perSiswa,
  });
}

class _SiswaData {
  final String nama;
  int tegur, panggil;
  _SiswaData(this.nama, this.tegur, this.panggil);
}

// ── Widgets shared ────────────────────────────────────────────────────────────

class _BigStatCard extends StatelessWidget {
  final String label, value;
  final Color color;
  const _BigStatCard(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: SC.shadow(),
          ),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value,
                style: TextStyle(
                    fontSize: 32, fontWeight: FontWeight.w900, color: color)),
            const SizedBox(height: 4),
            Text(label,
                style: const TextStyle(fontSize: 12, color: SC.textSub)),
          ]),
        ),
      );
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label, value;
  const _Legend(this.color, this.label, this.value);

  @override
  Widget build(BuildContext context) => Row(children: [
        Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
                color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12, color: SC.textSub)),
        if (value.isNotEmpty) ...[
          const SizedBox(width: 8),
          Text(value,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: SC.textDark)),
        ],
      ]);
}

class _SiswaBarChart extends StatelessWidget {
  final List<_SiswaData> data;
  const _SiswaBarChart({required this.data});

  @override
  Widget build(BuildContext context) {
    final maxY = data
            .fold(
                0,
                (m, s) =>
                    [m, s.tegur, s.panggil].reduce((a, b) => a > b ? a : b))
            .toDouble() +
        1;

    return BarChart(BarChartData(
      maxY: maxY,
      barGroups: List.generate(
          data.length,
          (i) => BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: data[i].tegur == 0 ? 0.01 : data[i].tegur.toDouble(),
                    color: SC.panggilBlue,
                    width: 10,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(3)),
                  ),
                  BarChartRodData(
                    toY: data[i].panggil == 0
                        ? 0.01
                        : data[i].panggil.toDouble(),
                    color: SC.tegurRed,
                    width: 10,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(3)),
                  ),
                ],
                barsSpace: 3,
              )),
      titlesData: FlTitlesData(
        leftTitles: AxisTitles(
            sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 28,
          interval: maxY <= 5 ? 1 : (maxY / 5).ceilToDouble(),
          getTitlesWidget: (v, _) => Text('${v.toInt()}',
              style: const TextStyle(fontSize: 10, color: SC.textSub)),
        )),
        rightTitles:
            const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
            sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 36,
          getTitlesWidget: (v, _) {
            final i = v.toInt();
            if (i < 0 || i >= data.length) return const SizedBox();
            final nama = data[i].nama.split(' ').first;
            return Padding(
              padding: const EdgeInsets.only(top: 4),
              child: RotatedBox(
                  quarterTurns: 3,
                  child: Text(nama,
                      style: const TextStyle(fontSize: 9, color: SC.textSub))),
            );
          },
        )),
      ),
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        getDrawingHorizontalLine: (_) =>
            FlLine(color: Colors.grey.withOpacity(0.15), strokeWidth: 1),
      ),
      borderData: FlBorderData(show: false),
      barTouchData: BarTouchData(
        touchTooltipData: BarTouchTooltipData(
          getTooltipItem: (group, _, rod, rodIndex) => BarTooltipItem(
            '${rodIndex == 0 ? "Tegur" : "Panggil"}: ${rod.toY.toInt()}',
            const TextStyle(
                color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    ));
  }
}

// ── Header ────────────────────────────────────────────────────────────────────

class _HomeHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(36, 20, 36, 12),
      child: Column(children: [
        ShaderMask(
          shaderCallback: (b) =>
              const LinearGradient(colors: [SC.sidebarTop, SC.sidebarBottom])
                  .createShader(b),
          child: const Text('SLBN CICENDO',
              style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                  color: Colors.white,
                  letterSpacing: 4)),
        ),
        const SizedBox(height: 4),
        const Text('KOTA BANDUNG',
            style: TextStyle(fontSize: 13, color: SC.textSub)),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
              width: 48, height: 2, color: SC.sidebarTop.withOpacity(0.2)),
          const SizedBox(width: 8),
          Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                  color: SC.sidebarTop, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Container(
              width: 48, height: 2, color: SC.sidebarTop.withOpacity(0.2)),
        ]),
      ]),
    );
  }
}

// ── Kelas Card ────────────────────────────────────────────────────────────────

class _KelasCard extends StatefulWidget {
  final String namaKelas;
  final VoidCallback onTap;
  const _KelasCard({required this.namaKelas, required this.onTap});
  @override
  State<_KelasCard> createState() => _KelasCardState();
}

class _KelasCardState extends State<_KelasCard>
    with SingleTickerProviderStateMixin {
  bool _hovered = false;
  late AnimationController _ctrl;
  late Animation<double> _scale;

  int _hadir = 0, _tidakHadir = 0, _tegur = 0, _panggil = 0, _totalSiswa = 0;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 120));
    _scale = Tween<double>(begin: 1.0, end: 0.96)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
    _fetchKelasData();
  }

  Future<void> _fetchKelasData() async {
    final kelasNum = widget.namaKelas.replaceAll('Kelas ', '').trim();
    final now = DateTime.now();
    final todayKey =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    final siswaRes = await ApiService.instance.getSiswa(kelas: kelasNum);
    if (siswaRes['status'] == 200) {
      _totalSiswa = (siswaRes['data'] as List).length;
    }

    final chartRes = await ApiService.instance.getChartGeneral(kelas: kelasNum);
    if (chartRes['status'] == 200) {
      _tegur = chartRes['data']['tegur'] ?? 0;
      _panggil = chartRes['data']['panggil'] ?? 0;
    }

    final laporanRes = await ApiService.instance.getLaporan(
      tanggal: todayKey,
      kelas: kelasNum,
    );
    if (laporanRes['status'] == 200) {
      final List laporan = laporanRes['data'];
      final hadirSet = <int>{};
      for (final group in laporan) {
        for (final item in (group['records'] as List)) {
          if (item['presensi'] == 'Hadir') hadirSet.add(item['id']);
        }
      }
      _hadir = hadirSet.length;
      _tidakHadir = _totalSiswa - _hadir;
    }

    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = _ChartData(
      hadir: _hadir,
      tidakHadir: _tidakHadir,
      belum: 0,
      tegur: _tegur,
      panggil: _panggil,
      totalSiswa: _totalSiswa,
    );

    return AnimatedBuilder(
      animation: _scale,
      builder: (_, child) => Transform.scale(scale: _scale.value, child: child),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTapDown: (_) => _ctrl.forward(),
          onTapUp: (_) {
            _ctrl.reverse();
            widget.onTap();
          },
          onTapCancel: () => _ctrl.reverse(),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              color: _hovered ? const Color(0xFFEFF6FF) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: _hovered
                      ? SC.sidebarTop.withOpacity(0.3)
                      : Colors.transparent,
                  width: 1.5),
              boxShadow: [
                BoxShadow(
                    color: _hovered
                        ? SC.sidebarTop.withOpacity(0.12)
                        : Colors.black.withOpacity(0.07),
                    blurRadius: _hovered ? 20 : 10,
                    offset: const Offset(0, 4))
              ],
            ),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 14, 12, 4),
                    child: Text(widget.namaKelas,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            fontStyle: FontStyle.italic,
                            color: _hovered ? SC.sidebarTop : SC.textDark)),
                  ),
                  Expanded(
                      flex: 5,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                        child: _MiniBarChart(
                            hadir: d.hadir.toDouble(),
                            tidakHadir: d.tidakHadir.toDouble(),
                            tegur: d.tegur.toDouble(),
                            panggil: d.panggil.toDouble(),
                            totalSiswa: d.totalSiswa.toDouble()),
                      )),
                  Expanded(
                      flex: 7,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                        child: _MiniPieChart(
                            hadir: d.hadir,
                            tidakHadir: d.tidakHadir,
                            totalSiswa: d.totalSiswa),
                      )),
                  if (_hovered)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Center(
                          child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 3),
                        decoration: BoxDecoration(
                            color: SC.sidebarTop.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20)),
                        child: const Text('Buka kelas →',
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: SC.sidebarTop)),
                      )),
                    ),
                ]),
          ),
        ),
      ),
    );
  }
}

// ── Model data kelas card ─────────────────────────────────────────────────────

class _ChartData {
  final int hadir, tidakHadir, belum, tegur, panggil, totalSiswa;
  const _ChartData({
    required this.hadir,
    required this.tidakHadir,
    required this.belum,
    required this.tegur,
    required this.panggil,
    required this.totalSiswa,
  });
}

// ── Mini charts ───────────────────────────────────────────────────────────────

class _MiniBarChart extends StatelessWidget {
  final double hadir, tidakHadir, tegur, panggil, totalSiswa;
  const _MiniBarChart({
    required this.hadir,
    required this.tidakHadir,
    required this.tegur,
    required this.panggil,
    required this.totalSiswa,
  });

  @override
  Widget build(BuildContext context) {
    final maxY = [hadir, tidakHadir, tegur, panggil, totalSiswa, 1.0]
            .reduce((a, b) => a > b ? a : b) +
        1.0;
    return BarChart(BarChartData(
      maxY: maxY,
      barGroups: [
        _bar(0, hadir, SC.presensiGreen),
        _bar(1, tidakHadir, SC.tegurRed),
        _bar(2, tegur, SC.sidebarTop),
        _bar(3, panggil, SC.panggilBlue),
      ],
      titlesData: FlTitlesData(
        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles:
            const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
            sideTitles: SideTitles(
          showTitles: true,
          getTitlesWidget: (v, _) {
            const labels = ['H', 'TA', 'T', 'P'];
            const colors = [
              SC.presensiGreen,
              SC.tegurRed,
              SC.sidebarTop,
              SC.panggilBlue
            ];
            final i = v.toInt();
            if (i < 0 || i >= labels.length) return const SizedBox();
            return Text(labels[i],
                style: TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                    color: colors[i]));
          },
          reservedSize: 16,
        )),
      ),
      gridData: FlGridData(
          show: true,
          drawHorizontalLine: true,
          horizontalInterval: maxY / 3,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: Colors.grey.withOpacity(0.15), strokeWidth: 1)),
      borderData: FlBorderData(show: false),
      barTouchData: BarTouchData(enabled: false),
    ));
  }

  BarChartGroupData _bar(int x, double y, Color color) =>
      BarChartGroupData(x: x, barRods: [
        BarChartRodData(
          toY: y == 0 ? 0.2 : y,
          color: color.withOpacity(0.8),
          width: 14,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
        )
      ]);
}

class _MiniPieChart extends StatelessWidget {
  final int hadir, tidakHadir, totalSiswa;
  const _MiniPieChart({
    required this.hadir,
    required this.tidakHadir,
    required this.totalSiswa,
  });

  @override
  Widget build(BuildContext context) {
    if (totalSiswa == 0) return const SizedBox();
    final pct = (hadir / totalSiswa * 100).round();
    return Row(children: [
      Expanded(
          child: PieChart(PieChartData(
        sectionsSpace: 2,
        centerSpaceRadius: 28,
        sections: [
          PieChartSectionData(
              value: hadir.toDouble(),
              color: SC.presensiGreen,
              title: '',
              radius: 30),
          PieChartSectionData(
              value: (totalSiswa - hadir).toDouble(),
              color: Colors.grey.withOpacity(0.25),
              title: '',
              radius: 28),
        ],
      ))),
      Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$pct%',
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: SC.presensiGreen)),
            const Text('Hadir',
                style: TextStyle(fontSize: 8, color: SC.textSub)),
            const SizedBox(height: 2),
            Text('${totalSiswa - hadir} absen',
                style: TextStyle(
                    fontSize: 8, color: SC.tegurRed.withOpacity(0.8))),
          ]),
    ]);
  }
}
