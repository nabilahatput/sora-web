// lib/screens/report_screen.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../utils/colors.dart';
import '../components/sidebar.dart';
import '../models/student.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import '../services/pdf_service.dart';
import 'home_screen.dart';
import 'scan_screen.dart';
import 'settings_popup.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});
  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  DateTime _date = DateTime.now();
  DateTime _now = DateTime.now();
  Timer? _timer;
  String _filterMapel = 'Semua';
  String _filterKelas = 'Semua';

  List<DailyRecord> _records = [];
  bool _loading = true;

  static const _mapelList = [
    'Matematika',
    'Bahasa Indonesia',
    'Bahasa Inggris',
    'IPAS',
    'Bahasa Sunda',
    'Pancasila',
    'PKPBI',
    'PenjasOr',
    'SBdP',
  ];

  List<String> get _kelasList {
    final user = AuthService.instance.currentUser;
    if (user?.kelasAkses != null) {
      return ['Kelas ${user!.kelasAkses}'];
    }
    return [
      'Semua',
      'Kelas 1',
      'Kelas 2',
      'Kelas 3',
      'Kelas 4',
      'Kelas 5',
      'Kelas 6'
    ];
  }

  String get _dateKey {
    final d = _date;
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  String get _dateStr => DateFormat('d MMM yyyy').format(_date);
  String get _timeStr => DateFormat('HH:mm:ss').format(_now);

  Future<void> _fetchReports() async {
    try {
      setState(() => _loading = true);
      final res = await ApiService.instance.getLaporan(
        tanggal: _dateKey,
        mapel: _filterMapel == 'Semua' ? null : _filterMapel,
        kelas: _filterKelas == 'Semua'
            ? null
            : _filterKelas.replaceAll('Kelas ', ''),
      );
      if (res['status'] == 200) {
        final data = res['data'];
        setState(() {
          _records =
              (data as List).map((e) => DailyRecord.fromJson(e)).toList();
          _loading = false;
        });
      } else {
        setState(() => _loading = false);
      }
    } catch (e) {
      setState(() => _loading = false);
    }
  }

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
    final user = AuthService.instance.currentUser;
    if (user?.kelasAkses != null) {
      _filterKelas = 'Kelas ${user!.kelasAkses}';
    }
    _fetchReports();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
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
          child: child!),
    );
    if (p != null) {
      setState(() => _date = p);
      _fetchReports();
    }
  }

  Future<void> _exportPdf() async {
    final pilihan = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: 500,
            constraints: const BoxConstraints(maxWidth: 500),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Export Laporan PDF',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: SC.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Pilih jenis laporan yang ingin diunduh',
                  style: TextStyle(
                    fontSize: 13,
                    color: SC.textSub,
                  ),
                ),
                const SizedBox(height: 20),
                _PdfOptionTile(
                  icon: Icons.today_rounded,
                  title: 'Hari Ini',
                  subtitle: _dateStr,
                  color: SC.sidebarTop,
                  onTap: () => Navigator.pop(ctx, 'today'),
                ),
                const SizedBox(height: 12),
                _PdfOptionTile(
                  icon: Icons.date_range_rounded,
                  title: 'Pilih Rentang Tanggal',
                  subtitle: 'Unduh laporan beberapa hari',
                  color: SC.panggilBlue,
                  onTap: () => Navigator.pop(ctx, 'range'),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Batal'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (pilihan == 'today') {
      await _exportPdfToday();
    } else if (pilihan == 'range') {
      await _exportPdfRange();
    }
  }

  Future<void> _exportPdfToday() async {
    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );
    }
    try {
      final pdf = await PdfService.instance.buildLaporanPdf(
        records: _records,
        label: '$_filterKelas | $_filterMapel',
        tanggal: _dateStr,
        totalSiswa: _totalSiswa,
        totalHadir: _totalHadir,
        totalTegur: _totalTegur,
        totalPanggil: _totalPanggil,
      );
      final fname = 'laporan_${_dateKey}_${_filterKelas.replaceAll(' ', '_')}';
      final path = await PdfService.instance.savePdf(pdf, fname);
      if (mounted) Navigator.pop(context);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                path != null ? 'PDF disimpan: $path' : 'Gagal menyimpan PDF.'),
            backgroundColor: path != null ? SC.presensiGreen : SC.tegurRed,
            behavior: SnackBarBehavior.floating));
      }
    } catch (e) {
      if (mounted) Navigator.pop(context);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Terjadi kesalahan saat membuat PDF.'),
            backgroundColor: SC.tegurRed,
            behavior: SnackBarBehavior.floating));
      }
    }
  }

  Future<void> _exportPdfRange() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: DateTime(2027),
      initialDateRange: DateTimeRange(
        start: _date.subtract(const Duration(days: 6)),
        end: _date,
      ),
      builder: (ctx, child) => Theme(
          data: ThemeData.light().copyWith(
              colorScheme: const ColorScheme.light(
                  primary: SC.sidebarTop, onPrimary: Colors.white)),
          child: Center(
            child: SizedBox(
              width: 360,
              height: 460,
              child: Material(
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: child,
              ),
            ),
          )),
    );
    if (range == null) return;

    final dariKey = DateFormat('yyyy-MM-dd').format(range.start);
    final sampaiKey = DateFormat('yyyy-MM-dd').format(range.end);
    final dariStr = DateFormat('d MMM yyyy').format(range.start);
    final sampaiStr = DateFormat('d MMM yyyy').format(range.end);

    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );
    }

    try {
      final res = await ApiService.instance.getLaporanRange(
        dari: dariKey,
        sampai: sampaiKey,
        mapel: _filterMapel == 'Semua' ? null : _filterMapel,
        kelas: _filterKelas == 'Semua'
            ? null
            : _filterKelas.replaceAll('Kelas ', ''),
      );

      if (mounted) Navigator.pop(context);

      if (res['status'] != 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Gagal mengambil data laporan.'),
              backgroundColor: SC.tegurRed,
              behavior: SnackBarBehavior.floating));
        }
        return;
      }

      final rangeRecords =
          (res['data'] as List).map((e) => DailyRecord.fromJson(e)).toList();

      final pdf = await PdfService.instance.buildLaporanPdfRange(
        records: rangeRecords,
        label: '$_filterKelas | $_filterMapel',
        dariStr: dariStr,
        sampaiStr: sampaiStr,
      );
      final fname =
          'laporan_${dariKey}_sd_${sampaiKey}_${_filterKelas.replaceAll(' ', '_')}';
      final path = await PdfService.instance.savePdf(pdf, fname);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                path != null ? 'PDF disimpan: $path' : 'Gagal menyimpan PDF.'),
            backgroundColor: path != null ? SC.presensiGreen : SC.tegurRed,
            behavior: SnackBarBehavior.floating));
      }
    } catch (e) {
      if (mounted) Navigator.pop(context);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Terjadi kesalahan saat membuat PDF.'),
            backgroundColor: SC.tegurRed,
            behavior: SnackBarBehavior.floating));
      }
    }
  }

  void _onNav(SoraPage page) {
    switch (page) {
      case SoraPage.beranda:
        Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const HomeScreen()),
            (_) => false);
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

  @override
  Widget build(BuildContext context) {
    final records = _records;
    return Scaffold(
      backgroundColor: SC.bgTop,
      body: Row(children: [
        SoraSidebar(
          activePage: SoraPage.laporan,
          activeKelas: _filterKelas == 'Semua' ? null : _filterKelas,
          activeMapel: _filterMapel == 'Semua' ? null : _filterMapel,
          onNav: _onNav,
          onMapelSelect: (mapel) {
            setState(() => _filterMapel = mapel);
            _fetchReports();
          },
          onBack: () => Navigator.pop(context),
        ),
        Expanded(
          child: Container(
            decoration: const BoxDecoration(gradient: SC.mainBg),
            child: Column(children: [
              _buildHeaderBar(),
              Container(
                color: Colors.transparent,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: Row(children: [
                  _StatCard('Total Siswa', '$_totalSiswa', SC.sidebarTop,
                      Icons.people_rounded),
                  const SizedBox(width: 12),
                  _StatCard('Hadir', '$_totalHadir', SC.presensiGreen,
                      Icons.check_circle_rounded),
                  const SizedBox(width: 12),
                  _StatCard('Total Tegur', '$_totalTegur', SC.tegurRed,
                      Icons.warning_amber_rounded),
                  const SizedBox(width: 12),
                  _StatCard('Total Panggil', '$_totalPanggil', SC.panggilBlue,
                      Icons.campaign_rounded),
                ]),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: SC.shadow(),
                    ),
                    clipBehavior: Clip.hardEdge,
                    child: _loading
                        ? const Center(child: CircularProgressIndicator())
                        : records.isEmpty
                            ? _EmptyState(date: _dateStr)
                            : _buildTable(records),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _buildHeaderBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Row(children: [
        const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Laporan Siswa',
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: SC.textDark)),
          Text('SLBN CICENDO  –  Laporan Harian',
              style: TextStyle(fontSize: 11, color: SC.textSub)),
        ]),
        const Spacer(),
        _HeaderDropdown(
            icon: Icons.class_rounded,
            color: SC.panggilBlue,
            value: _filterKelas,
            items: _kelasList,
            onChanged: (v) {
              setState(() => _filterKelas = v!);
              _fetchReports();
            }),
        const SizedBox(width: 8),
        _HeaderDropdown(
            icon: Icons.book_rounded,
            color: SC.sidebarTop,
            value: _filterMapel,
            items: const ['Semua', ..._mapelList],
            onChanged: (v) {
              setState(() => _filterMapel = v!);
              _fetchReports();
            }),
        const SizedBox(width: 8),
        GestureDetector(
            onTap: _pickDate,
            child: _HeaderChip(
                icon: Icons.calendar_today_rounded, label: _dateStr)),
        const SizedBox(width: 8),
        _HeaderChip(
            icon: Icons.access_time_rounded,
            label: _timeStr,
            showBorder: false,
            bg: SC.bgTop),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: _exportPdf,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
                color: SC.tegurRed.withValues(alpha: 0.08),
                border: Border.all(color: SC.tegurRed),
                borderRadius: BorderRadius.circular(8)),
            child: const Row(children: [
              Icon(Icons.picture_as_pdf_rounded, size: 15, color: SC.tegurRed),
              SizedBox(width: 5),
              Text('PDF',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: SC.tegurRed)),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _buildTable(List<DailyRecord> records) {
    final rows = <_FR>[];
    for (final rec in records) {
      for (final s in rec.records) {
        rows.add(_FR(rec.namaKelas, rec.mapel, s));
      }
    }
    return Column(children: [
      Container(
        decoration: const BoxDecoration(gradient: SC.sidebarGradient),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: const Row(children: [
          SizedBox(width: 36, child: _TH('No')),
          Expanded(flex: 2, child: _TH('Kelas')),
          Expanded(flex: 2, child: _TH('Mata Pelajaran')),
          Expanded(flex: 3, child: _TH('Nama Siswa')),
          Expanded(flex: 2, child: _TH('NIS')),
          Expanded(flex: 2, child: Center(child: _TH('Presensi'))),
          Expanded(flex: 1, child: Center(child: _TH('Tegur'))),
          Expanded(flex: 1, child: Center(child: _TH('Panggil'))),
        ]),
      ),
      Expanded(
          child: ListView.builder(
        itemCount: rows.length,
        itemBuilder: (_, i) => _ReportRow(row: rows[i], index: i),
      )),
    ]);
  }
}

// ── Widgets ───────────────────────────────────────────────────────────────────

class _FR {
  final String kelas, mapel;
  final StudentRecord record;
  _FR(this.kelas, this.mapel, this.record);
}

class _TH extends StatelessWidget {
  final String text;
  const _TH(this.text);
  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(
          color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700));
}

class _ReportRow extends StatelessWidget {
  final _FR row;
  final int index;
  const _ReportRow({required this.row, required this.index});
  Color get _pc =>
      row.record.presensi == 'Hadir' ? SC.presensiGreen : SC.textLight;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: index % 2 == 0 ? Colors.white : const Color(0xFFF7F8FC),
        border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Row(children: [
        SizedBox(
            width: 36,
            child: Text('${index + 1}',
                style: const TextStyle(
                    fontSize: 12,
                    color: SC.textSub,
                    fontWeight: FontWeight.w600))),
        Expanded(
            flex: 2,
            child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: SC.sidebarTop.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(6),
                ),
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
                    fontWeight: FontWeight.w600,
                    color: SC.textDark))),
        Expanded(
            flex: 2,
            child: Text(row.record.nis,
                style: const TextStyle(
                    fontSize: 12, color: SC.textSub, fontFamily: 'monospace'))),
        Expanded(
            flex: 2,
            child: Center(
                child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                        color: _pc.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20)),
                    child: Text(row.record.presensi,
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _pc))))),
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
  }
}

class _StatCard extends StatelessWidget {
  final String label, value;
  final Color color;
  final IconData icon;
  const _StatCard(this.label, this.value, this.color, this.icon);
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

class _EmptyState extends StatelessWidget {
  final String date;
  const _EmptyState({required this.date});
  @override
  Widget build(BuildContext context) => Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.inbox_rounded, size: 60, color: Colors.grey.shade300),
        const SizedBox(height: 12),
        Text('Belum ada data untuk $date',
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.w700, color: SC.textSub)),
        const SizedBox(height: 6),
        const Text('Buka kelas, lakukan presensi, lalu simpan.',
            style: TextStyle(fontSize: 13, color: SC.textLight)),
      ]));
}

class _HeaderDropdown extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final List<String> items;
  final void Function(String?) onChanged;
  const _HeaderDropdown(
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
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: SC.textDark,
                fontFamily: 'Georgia'),
            borderRadius: BorderRadius.circular(10),
            items: items
                .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                .toList(),
            onChanged: onChanged,
          )),
        ]),
      );
}

class _HeaderChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool showBorder;
  final Color? bg;
  const _HeaderChip(
      {required this.icon,
      required this.label,
      this.showBorder = true,
      this.bg});
  @override
  Widget build(BuildContext context) => Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: bg ?? Colors.white,
          border: showBorder ? Border.all(color: SC.sidebarBorder) : null,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(children: [
          Icon(icon, size: 14, color: SC.sidebarTop),
          const SizedBox(width: 6),
          Text(label,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: SC.textDark)),
          if (showBorder) ...[
            const SizedBox(width: 3),
            const Icon(Icons.keyboard_arrow_down_rounded,
                size: 14, color: SC.textLight)
          ],
        ]),
      );
}

class _PdfOptionTile extends StatefulWidget {
  final IconData icon;
  final String title, subtitle;
  final Color color;
  final VoidCallback onTap;
  const _PdfOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });
  @override
  State<_PdfOptionTile> createState() => _PdfOptionTileState();
}

class _PdfOptionTileState extends State<_PdfOptionTile> {
  bool _hovered = false;
  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: _hovered
                ? widget.color.withValues(alpha: 0.08)
                : Colors.grey.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: _hovered
                    ? widget.color.withValues(alpha: 0.4)
                    : Colors.grey.withValues(alpha: 0.15)),
          ),
          child: Row(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                  color: widget.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(widget.icon, color: widget.color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.title,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: SC.textDark)),
                  Text(widget.subtitle,
                      style: const TextStyle(fontSize: 11, color: SC.textSub)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                color: widget.color.withValues(alpha: 0.6), size: 20),
          ]),
        ),
      ),
    );
  }
}
