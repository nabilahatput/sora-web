// lib/screens/ortu_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../utils/colors.dart';
import '../models/student.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import 'login_screen.dart';

class OrtuScreen extends StatefulWidget {
  const OrtuScreen({super.key});
  @override
  State<OrtuScreen> createState() => _OrtuScreenState();
}

class _OrtuScreenState extends State<OrtuScreen> {
  DateTime _date = DateTime.now();
  String _filterMapel = 'Semua';
  List<_AnakRow> _rows = [];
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

  String get _dateKey {
    final d = _date;
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  String get _dateStr => DateFormat('d MMM yyyy').format(_date);
  String get _timeStr => DateFormat('HH.mm').format(DateTime.now());
  String get _nisAnak => AuthService.instance.currentUser?.nisAnak ?? '';

  int get _totalHadir =>
      _rows.where((r) => r.record.presensi == 'Hadir').length;
  int get _totalTegur => _rows.fold(0, (s, r) => s + r.record.tegurCount);
  int get _totalPanggil => _rows.fold(0, (s, r) => s + r.record.panggilCount);

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.instance.getLaporan(
        tanggal: _dateKey,
        mapel: _filterMapel == 'Semua' ? null : _filterMapel,
        kelas: null,
      );
      if (res['status'] == 200) {
        final list =
            (res['data'] as List).map((e) => DailyRecord.fromJson(e)).toList();

        final rows = <_AnakRow>[];
        for (final rec in list) {
          for (final s in rec.records) {
            if (s.nis == _nisAnak) {
              rows.add(_AnakRow(
                tanggal: _dateKey,
                mapel: rec.mapel,
                namaKelas: rec.namaKelas,
                record: s,
              ));
            }
          }
        }

        setState(() {
          _rows = rows;
          _loading = false;
        });
      } else {
        setState(() => _loading = false);
      }
    } catch (e) {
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
          child: child!),
    );
    if (p != null) {
      setState(() => _date = p);
      _fetchData();
    }
  }

  void _logout() {
    showDialog(
        context: context,
        builder: (_) => AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              title: const Text('Keluar',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              content: const Text('Apakah Anda yakin ingin keluar?'),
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

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.currentUser;

    return Scaffold(
      backgroundColor: SC.bgTop,
      body: Container(
        decoration: const BoxDecoration(gradient: SC.mainBg),
        child: Column(children: [
          // ── Header ──────────────────────────────────────────────────────
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            child: Row(children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [SC.sidebarTop, SC.sidebarBottom],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(10)),
                child: Image.asset('assets/images/logo_sora.jpg',
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Icon(
                        Icons.school_rounded,
                        color: Colors.white,
                        size: 24)),
              ),
              const SizedBox(width: 12),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Laporan Murid',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: SC.textDark)),
                Text('NIS: $_nisAnak',
                    style: const TextStyle(fontSize: 11, color: SC.textSub)),
              ]),
              const Spacer(),
              _Dd(
                  icon: Icons.book_rounded,
                  color: SC.sidebarTop,
                  value: _filterMapel,
                  items: const ['Semua', ..._mapelList],
                  onChanged: (v) {
                    setState(() => _filterMapel = v!);
                    _fetchData();
                  }),
              const SizedBox(width: 8),
              GestureDetector(
                  onTap: _pickDate,
                  child:
                      _Ch(icon: Icons.calendar_today_rounded, label: _dateStr)),
              const SizedBox(width: 8),
              _Ch(
                  icon: Icons.access_time_rounded,
                  label: _timeStr,
                  showBorder: false,
                  bg: SC.bgTop),
              const SizedBox(width: 16),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                    color: SC.sidebarTop.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: SC.sidebarTop.withValues(alpha: 0.2))),
                child: Row(children: [
                  Container(
                      width: 30,
                      height: 30,
                      decoration: const BoxDecoration(
                          color: SC.sidebarTop, shape: BoxShape.circle),
                      child: Center(
                          child: Text(user?.initials ?? 'OT',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900)))),
                  const SizedBox(width: 8),
                  const Text('Orang Tua',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: SC.textDark)),
                ]),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                  onTap: _logout,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: Colors.red.withValues(alpha: 0.3))),
                    child: Row(children: [
                      Icon(Icons.logout_rounded,
                          size: 15, color: Colors.red.shade400),
                      const SizedBox(width: 5),
                      Text('Keluar',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.red.shade400)),
                    ]),
                  )),
            ]),
          ),

          // ── Stat cards ──────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
            child: Row(children: [
              _StatCard('Total Hadir', '$_totalHadir/${_rows.length}',
                  SC.presensiGreen, Icons.check_circle_rounded),
              const SizedBox(width: 12),
              _StatCard('Total Tegur', '$_totalTegur', SC.tegurRed,
                  Icons.warning_amber_rounded),
              const SizedBox(width: 12),
              _StatCard('Total Panggil', '$_totalPanggil', SC.panggilBlue,
                  Icons.campaign_rounded),
              const SizedBox(width: 12),
              _StatCard('Mata Pelajaran', '${_mapelList.length}', SC.sidebarTop,
                  Icons.book_rounded),
            ]),
          ),

          // ── Tabel ────────────────────────────────────────────────────
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: SC.shadow(),
                ),
                clipBehavior: Clip.hardEdge,
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _rows.isEmpty
                        ? _EmptyState(nisAnak: _nisAnak)
                        : Column(children: [
                            Container(
                              decoration: const BoxDecoration(
                                  gradient: SC.sidebarGradient),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 12),
                              child: const Row(children: [
                                SizedBox(width: 36, child: _TH('No')),
                                Expanded(flex: 2, child: _TH('Tanggal')),
                                Expanded(flex: 2, child: _TH('Kelas')),
                                Expanded(flex: 2, child: _TH('Mata Pelajaran')),
                                Expanded(
                                    flex: 2,
                                    child: Center(child: _TH('Presensi'))),
                                Expanded(
                                    flex: 1,
                                    child: Center(child: _TH('Tegur'))),
                                Expanded(
                                    flex: 1,
                                    child: Center(child: _TH('Panggil'))),
                              ]),
                            ),
                            Expanded(
                                child: ListView.builder(
                              itemCount: _rows.length,
                              itemBuilder: (_, i) =>
                                  _OrtuRow(row: _rows[i], index: i),
                            )),
                          ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _AnakRow {
  final String tanggal, mapel, namaKelas;
  final StudentRecord record;
  _AnakRow({
    required this.tanggal,
    required this.mapel,
    required this.namaKelas,
    required this.record,
  });
}

class _OrtuRow extends StatelessWidget {
  final _AnakRow row;
  final int index;
  const _OrtuRow({required this.row, required this.index});
  Color get _pc =>
      row.record.presensi == 'Hadir' ? SC.presensiGreen : SC.textLight;
  @override
  Widget build(BuildContext context) {
    final dateStr =
        DateFormat('d MMM yyyy').format(DateTime.parse(row.tanggal));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
          color: index % 2 == 0 ? Colors.white : const Color(0xFFF7F8FC),
          border: Border(bottom: BorderSide(color: Colors.grey.shade100))),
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
            child: Text(dateStr,
                style: const TextStyle(fontSize: 12, color: SC.textDark))),
        Expanded(
            flex: 2,
            child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                    color: SC.sidebarTop.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(6)),
                child: Text(row.namaKelas,
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: SC.sidebarTop)))),
        Expanded(
            flex: 2,
            child: Text(row.mapel,
                style: const TextStyle(fontSize: 12, color: SC.textSub))),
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

class _TH extends StatelessWidget {
  final String text;
  const _TH(this.text);
  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(
          color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700));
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
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: color, size: 18)),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value,
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w900, color: color)),
            Text(label,
                style: const TextStyle(fontSize: 10, color: SC.textSub)),
          ]),
        ]),
      ));
}

class _EmptyState extends StatelessWidget {
  final String nisAnak;
  const _EmptyState({required this.nisAnak});
  @override
  Widget build(BuildContext context) => Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.inbox_rounded, size: 60, color: Colors.grey.shade300),
        const SizedBox(height: 12),
        Text('Belum ada data untuk NIS $nisAnak',
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.w700, color: SC.textSub)),
        const SizedBox(height: 6),
        const Text('Data akan muncul setelah guru melakukan presensi.',
            style: TextStyle(fontSize: 13, color: SC.textLight)),
      ]));
}

class _Dd extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final List<String> items;
  final void Function(String?) onChanged;
  const _Dd(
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

class _Ch extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool showBorder;
  final Color? bg;
  const _Ch(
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
            borderRadius: BorderRadius.circular(8)),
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
