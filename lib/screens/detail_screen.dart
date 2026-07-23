// lib/screens/detail_screen.dart

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../utils/colors.dart';
import '../components/sidebar.dart';
import '../models/student.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/esp_service.dart';
import 'home_screen.dart';
import 'report_screen.dart';
import 'scan_screen.dart';
import 'settings_popup.dart';

class DetailScreen extends StatefulWidget {
  final String namaKelas;
  // FIX: parameter opsional supaya halaman bisa dibuka langsung dengan
  // mapel tertentu (misalnya saat diklik dari dropdown "Kelas" di sidebar).
  // Kalau tidak diisi, default tetap 'Matematika' seperti sebelumnya.
  final String? initialMapel;
  const DetailScreen({super.key, required this.namaKelas, this.initialMapel});
  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  late List<Student> _students;
  late String _selectedMapel;
  DateTime _date = DateTime.now();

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

  @override
  void initState() {
    super.initState();
    _selectedMapel = (widget.initialMapel != null &&
            _mapelList.contains(widget.initialMapel))
        ? widget.initialMapel!
        : 'Matematika';
    _students = [];
    _loadSiswa();
    EspService.instance.connect();
  }

  @override
  void didUpdateWidget(covariant DetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.initialMapel != widget.initialMapel &&
        widget.initialMapel != null) {
      _selectedMapel = widget.initialMapel!;

      for (final s in _students) {
        s.isSelected = false;
      }

      _loadStatusMapel();
    }
  }

  @override
  void dispose() {
    EspService.instance.disconnect();
    super.dispose();
  }

  Future<void> _loadSiswa() async {
    final kelasNum = widget.namaKelas.replaceAll('Kelas ', '').trim();
    final result = await ApiService.instance.getSiswa(kelas: kelasNum);
    if (result['status'] == 200) {
      final List data = result['data'];
      setState(() {
        _students = data
            .map((s) => Student(
                  id: s['id'],
                  nama: s['nama'],
                  nis: s['nis'],
                  espIp: s['esp_ip'] ?? '',
                ))
            .toList();
      });
      await _loadStatusMapel();
    }
  }

  Future<void> _loadStatusMapel() async {
    final kelasNum = widget.namaKelas.replaceAll('Kelas ', '').trim();
    final result = await ApiService.instance.getLaporan(
      tanggal: _dateKey,
      mapel: _selectedMapel,
      kelas: kelasNum,
    );

    // Reset SEMUA siswa dulu sebelum apply data baru —
    // termasuk isSelected agar centang tidak kebawa saat pindah mapel
    for (final s in _students) {
      s.presensi = 'Belum';
      s.tegurCount = 0;
      s.panggilCount = 0;
      s.isSelected = false;
    }

    if (result['status'] == 200) {
      final List laporan = result['data'];
      for (final group in laporan) {
        final List records = group['records'];
        for (final item in records) {
          final siswaId = item['id'];
          final match = _students.where((s) => s.id == siswaId);
          if (match.isEmpty) continue;
          final s = match.first;
          if (item['presensi'] == 'Hadir') s.presensi = 'Hadir';
          s.tegurCount = (item['tegurCount'] ?? 0) as int;
          s.panggilCount = (item['panggilCount'] ?? 0) as int;
        }
      }
    }

    if (mounted) setState(() {});
  }

  String get _dateKey {
    final d = _date;
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  String get _timeStr => DateFormat('HH.mm').format(DateTime.now());
  String get _dateStr => DateFormat('d MMM yyyy').format(_date);

  bool get _allSelected => _students.every((s) => s.isSelected);

  void _actionTegur() {
    final guruId = AuthService.instance.currentUser?.guruId;
    for (final s in _students.where((s) => s.isSelected)) {
      ApiService.instance.tegur(
        siswaId: s.id.toString(),
        mapel: _selectedMapel,
        tanggal: _dateKey,
        guruId: guruId ?? 1,
      );
      setState(() => s.tegurCount++);
      if (s.espIp.isNotEmpty) EspService.instance.sendToIp('RED', s.espIp);
    }
  }

  void _actionPresensi() {
    final guruId = AuthService.instance.currentUser?.guruId;
    for (final s
        in _students.where((s) => s.isSelected && s.presensi == 'Belum')) {
      ApiService.instance.presensi(
        siswaId: s.id.toString(),
        mapel: _selectedMapel,
        tanggal: _dateKey,
        guruId: guruId ?? 1,
      );
      setState(() => s.presensi = 'Hadir');
      if (s.espIp.isNotEmpty) EspService.instance.sendToIp('GREEN', s.espIp);
    }
  }

  void _actionPanggil() {
    final guruId = AuthService.instance.currentUser?.guruId;
    for (final s in _students.where((s) => s.isSelected)) {
      ApiService.instance.panggil(
        siswaId: s.id.toString(),
        mapel: _selectedMapel,
        tanggal: _dateKey,
        guruId: guruId ?? 1,
      );
      setState(() => s.panggilCount++);
      if (s.espIp.isNotEmpty) EspService.instance.sendToIp('BLUE', s.espIp);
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
        child: child!,
      ),
    );
    if (p != null) {
      setState(() => _date = p);
      _loadStatusMapel();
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
      case SoraPage.laporan:
        Navigator.push(
            context, MaterialPageRoute(builder: (_) => const ReportScreen()));
        break;
      case SoraPage.pindai:
        Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => ScanScreen(namaKelas: widget.namaKelas)));
        break;
      case SoraPage.tentang:
        showDialog(context: context, builder: (_) => const SettingsPopup());
        break;
      default:
        break;
    }
  }

  // FIX: dipanggil saat user klik mapel lain dari dropdown sidebar
  // ketika sedang berada di DetailScreen ini.
  void _onMapelSelectFromSidebar(String mapel) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => DetailScreen(
          key: ValueKey('${widget.namaKelas}-$mapel'),
          namaKelas: widget.namaKelas,
          initialMapel: mapel,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SC.bgTop,
      body: Row(children: [
        SoraSidebar(
          activePage: SoraPage.kelas,
          activeKelas: widget.namaKelas,
          activeMapel: _selectedMapel,
          onNav: _onNav,
          onMapelSelect: _onMapelSelectFromSidebar,
          onBack: () => Navigator.pop(context),
        ),
        Expanded(
          child: Container(
            decoration: const BoxDecoration(gradient: SC.mainBg),
            child: Column(children: [
              _buildHeaderBar(),
              _buildActionBar(),
              Expanded(child: _buildTable()),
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
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.namaKelas,
              style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: SC.textDark)),
          const Text('SLBN CICENDO • Data Siswa',
              style: TextStyle(fontSize: 11, color: SC.textSub)),
        ]),
        const Spacer(),
        _Dropdown(
            icon: Icons.book_rounded,
            color: SC.sidebarTop,
            value: _selectedMapel,
            items: _mapelList,
            onChanged: (v) {
              if (v == null) return;

              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => DetailScreen(
                    key: ValueKey('${widget.namaKelas}-$v'),
                    namaKelas: widget.namaKelas,
                    initialMapel: v,
                  ),
                ),
              );
            }),
        const SizedBox(width: 10),
        GestureDetector(
            onTap: _pickDate,
            child: _Chip(icon: Icons.calendar_today_rounded, label: _dateStr)),
        const SizedBox(width: 10),
        _Chip(
            icon: Icons.access_time_rounded,
            label: _timeStr,
            bordered: false,
            bg: SC.bgTop),
      ]),
    );
  }

  Widget _buildActionBar() {
    final selectedCount = _students.where((s) => s.isSelected).length;
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: SC.sidebarBorder),
          ),
          child: Row(children: [
            Checkbox(
              value: _allSelected,
              tristate: true,
              onChanged: (v) => setState(() {
                for (final s in _students) {
                  s.isSelected = v ?? false;
                }
              }),
              activeColor: SC.sidebarTop,
              checkColor: Colors.white,
              side: BorderSide(color: SC.textSub.withValues(alpha: 0.5)),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
            ),
            const Text('Select All',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: SC.textDark)),
          ]),
        ),
        const Spacer(),
        _ActionBtn(
            icon: Icons.warning_amber_rounded,
            label: 'Tegur',
            color: SC.tegurRed,
            onTap: _actionTegur,
            enabled: selectedCount > 0),
        const SizedBox(width: 10),
        _ActionBtn(
            icon: Icons.check_circle_rounded,
            label: 'Presensi',
            color: SC.presensiGreen,
            onTap: _actionPresensi,
            enabled: selectedCount > 0),
        const SizedBox(width: 10),
        _ActionBtn(
            icon: Icons.campaign_rounded,
            label: 'Panggil',
            color: SC.panggilBlue,
            onTap: _actionPanggil,
            enabled: selectedCount > 0),
      ]),
    );
  }

  Widget _buildTable() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: SC.shadow(),
        ),
        clipBehavior: Clip.hardEdge,
        child: Column(children: [
          Container(
            decoration: const BoxDecoration(gradient: SC.sidebarGradient),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: const Row(children: [
              SizedBox(width: 40, child: _TH('No')),
              Expanded(flex: 4, child: _TH('Nama Siswa')),
              Expanded(flex: 3, child: _TH('NIS')),
              Expanded(flex: 2, child: Center(child: _TH('Presensi'))),
              Expanded(flex: 2, child: Center(child: _TH('Tegur'))),
              Expanded(flex: 2, child: Center(child: _TH('Panggil'))),
              SizedBox(width: 52, child: Center(child: _TH('Pilih'))),
            ]),
          ),
          Expanded(
            child: _students.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    itemCount: _students.length,
                    itemBuilder: (_, i) => _StudentRow(
                      student: _students[i],
                      index: i,
                      onToggleSelect: () => setState(() =>
                          _students[i].isSelected = !_students[i].isSelected),
                      onTapPresensi: () {
                        if (_students[i].presensi == 'Belum') {
                          final guruId =
                              AuthService.instance.currentUser?.guruId;
                          ApiService.instance.presensi(
                            siswaId: _students[i].id.toString(),
                            mapel: _selectedMapel,
                            tanggal: _dateKey,
                            guruId: guruId ?? 1,
                          );
                          setState(() => _students[i].presensi = 'Hadir');
                          EspService.instance
                              .sendToIp('GREEN', _students[i].espIp);
                        }
                      },
                      onTegurUp: () {
                        final guruId = AuthService.instance.currentUser?.guruId;
                        ApiService.instance.tegur(
                          siswaId: _students[i].id.toString(),
                          mapel: _selectedMapel,
                          tanggal: _dateKey,
                          guruId: guruId ?? 1,
                        );
                        setState(() => _students[i].tegurCount++);
                        EspService.instance.sendToIp('RED', _students[i].espIp);
                      },
                      onTegurDown: () => setState(() {
                        if (_students[i].tegurCount > 0) {
                          _students[i].tegurCount--;
                        }
                      }),
                      onPanggilUp: () {
                        final guruId = AuthService.instance.currentUser?.guruId;
                        ApiService.instance.panggil(
                          siswaId: _students[i].id.toString(),
                          mapel: _selectedMapel,
                          tanggal: _dateKey,
                          guruId: guruId ?? 1,
                        );
                        setState(() => _students[i].panggilCount++);
                        EspService.instance
                            .sendToIp('BLUE', _students[i].espIp);
                      },
                      onPanggilDown: () => setState(() {
                        if (_students[i].panggilCount > 0) {
                          _students[i].panggilCount--;
                        }
                      }),
                    ),
                  ),
          ),
        ]),
      ),
    );
  }
}

// ── Student Row ───────────────────────────────────────────────────────────────

class _StudentRow extends StatelessWidget {
  final Student student;
  final int index;
  final VoidCallback onToggleSelect, onTapPresensi;
  final VoidCallback onTegurUp, onTegurDown, onPanggilUp, onPanggilDown;

  const _StudentRow({
    required this.student,
    required this.index,
    required this.onToggleSelect,
    required this.onTapPresensi,
    required this.onTegurUp,
    required this.onTegurDown,
    required this.onPanggilUp,
    required this.onPanggilDown,
  });

  static const _avatarColors = [
    Color(0xFF1976D2),
    Color(0xFF388E3C),
    Color(0xFFF57C00),
    Color(0xFF7B1FA2),
    Color(0xFFD32F2F),
    Color(0xFF0097A7),
    Color(0xFF5D4037),
    Color(0xFF455A64),
  ];

  @override
  Widget build(BuildContext context) {
    final avatarColor = _avatarColors[index % _avatarColors.length];
    return Container(
      decoration: BoxDecoration(
        color: index % 2 == 0 ? Colors.white : const Color(0xFFF7F8FC),
        border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(children: [
        SizedBox(
            width: 40,
            child: Text('${index + 1}',
                style: const TextStyle(
                    fontSize: 13,
                    color: SC.textSub,
                    fontWeight: FontWeight.w600))),
        CircleAvatar(
            radius: 16,
            backgroundColor: avatarColor,
            child: Text(student.initials,
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: Colors.white))),
        const SizedBox(width: 10),
        Expanded(
            flex: 4,
            child: Text(student.nama,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: SC.textDark),
                overflow: TextOverflow.ellipsis)),
        Expanded(
            flex: 3,
            child: Text(student.nis,
                style: const TextStyle(
                    fontSize: 12, color: SC.textSub, fontFamily: 'monospace'))),
        Expanded(
            flex: 2,
            child: Center(
                child: GestureDetector(
              onTap: onTapPresensi,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: student.presensiColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: student.presensiColor.withValues(alpha: 0.3)),
                ),
                child: Text(student.presensi,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: student.presensiColor)),
              ),
            ))),
        Expanded(
            flex: 2,
            child: Center(
                child: Row(mainAxisSize: MainAxisSize.min, children: [
              _CBtn(Icons.remove, onTegurDown),
              SizedBox(
                  width: 28,
                  child: Center(
                      child: Text(
                          student.tegurCount > 0
                              ? '${student.tegurCount}x'
                              : '-',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: student.tegurCount > 0
                                  ? SC.tegurRed
                                  : Colors.grey.shade400)))),
              _CBtn(Icons.add, onTegurUp),
            ]))),
        Expanded(
            flex: 2,
            child: Center(
                child: Row(mainAxisSize: MainAxisSize.min, children: [
              _CBtn(Icons.remove, onPanggilDown),
              SizedBox(
                  width: 28,
                  child: Center(
                      child: Text(
                          student.panggilCount > 0
                              ? '${student.panggilCount}x'
                              : '-',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: student.panggilCount > 0
                                  ? SC.panggilBlue
                                  : Colors.grey.shade400)))),
              _CBtn(Icons.add, onPanggilUp),
            ]))),
        SizedBox(
            width: 52,
            child: Center(
                child: Checkbox(
              value: student.isSelected,
              activeColor: SC.sidebarTop,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4)),
              onChanged: (_) => onToggleSelect(),
            ))),
      ]),
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────

class _TH extends StatelessWidget {
  final String text;
  const _TH(this.text);
  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(
          color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700));
}

class _CBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CBtn(this.icon, this.onTap);
  @override
  Widget build(BuildContext context) => GestureDetector(
      onTap: onTap,
      child: Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
              color: Colors.grey.shade200, shape: BoxShape.circle),
          child: Icon(icon, size: 12, color: SC.textSub)));
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool enabled;
  const _ActionBtn(
      {required this.icon,
      required this.label,
      required this.color,
      required this.onTap,
      this.enabled = true});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
        onTap: enabled ? onTap : null,
        child: Column(children: [
          Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: enabled ? color : color.withValues(alpha: 0.4),
                shape: BoxShape.circle,
                boxShadow: enabled
                    ? [
                        BoxShadow(
                            color: color.withValues(alpha: 0.4),
                            blurRadius: 8,
                            offset: const Offset(0, 3))
                      ]
                    : [],
              ),
              child: Icon(icon, color: Colors.white, size: 22)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(
                  fontSize: 10,
                  color: SC.textSub,
                  fontWeight: FontWeight.w600)),
        ]));
  }
}

class _Dropdown extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final List<String> items;
  final void Function(String?) onChanged;
  const _Dropdown(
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

class _Chip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool bordered;
  final Color? bg;
  const _Chip(
      {required this.icon, required this.label, this.bordered = true, this.bg});
  @override
  Widget build(BuildContext context) => Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: bg ?? Colors.white,
          border: bordered ? Border.all(color: SC.sidebarBorder) : null,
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
          if (bordered) ...[
            const SizedBox(width: 3),
            const Icon(Icons.keyboard_arrow_down_rounded,
                size: 14, color: SC.textLight)
          ],
        ]),
      );
}
