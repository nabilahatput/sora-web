// lib/components/traffic_chart.dart
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../utils/colors.dart';
import '../services/api_service.dart';

enum TrafficMode { mingguan, bulanan, semester, tahunan }

extension on TrafficMode {
  String get apiValue => switch (this) {
        TrafficMode.mingguan => 'mingguan',
        TrafficMode.bulanan => 'bulanan',
        TrafficMode.semester => 'semester',
        TrafficMode.tahunan => 'tahunan',
      };
  String get label => switch (this) {
        TrafficMode.mingguan => 'Mingguan',
        TrafficMode.bulanan => 'Bulanan',
        TrafficMode.semester => 'Semester',
        TrafficMode.tahunan => 'Tahunan',
      };
}

class _TrafficPoint {
  final String label;
  final int presensi, tegur, panggil;
  _TrafficPoint(this.label, this.presensi, this.tegur, this.panggil);
}

class TrafficChartCard extends StatefulWidget {
  final String namaKelas;
  const TrafficChartCard({super.key, required this.namaKelas});

  @override
  State<TrafficChartCard> createState() => _TrafficChartCardState();
}

class _TrafficChartCardState extends State<TrafficChartCard> {
  TrafficMode _mode = TrafficMode.mingguan;
  bool _loading = true;
  List<_TrafficPoint> _points = [];

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void didUpdateWidget(covariant TrafficChartCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.namaKelas != widget.namaKelas) _fetch();
  }

  Future<void> _fetch() async {
    setState(() => _loading = true);
    try {
      final kelasNum = widget.namaKelas.replaceAll('Kelas ', '').trim();
      final res = await ApiService.instance.getTraffic(
        mode: _mode.apiValue,
        kelas: kelasNum,
      );
      if (res['status'] == 200) {
        final List data = res['data']['data'];
        _points = data
            .map((e) => _TrafficPoint(
                  '${e['label']}',
                  (e['presensi'] ?? 0) as int,
                  (e['tegur'] ?? 0) as int,
                  (e['panggil'] ?? 0) as int,
                ))
            .toList();
      } else {
        _points = [];
      }
    } catch (_) {
      _points = [];
    }
    if (mounted) setState(() => _loading = false);
  }

  void _changeMode(TrafficMode m) {
    if (m == _mode) return;
    setState(() => _mode = m);
    _fetch();
  }

  String _shortLabel(String raw) {
    switch (_mode) {
      case TrafficMode.mingguan:
        const hariSingkat = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
        const mapInggris = {
          'Mon': 'Sen',
          'Tue': 'Sel',
          'Wed': 'Rab',
          'Thu': 'Kam',
          'Fri': 'Jum',
          'Sat': 'Sab',
          'Sun': 'Min',
        };

        // Kasus 1: label dari API berupa string ala JS Date.toString(),
        // contoh "Fri Jul 10 2026 00:00:00 GMT+0000 (Coordinated Universal Time)"
        final match = RegExp(r'^[A-Za-z]{3}').firstMatch(raw);
        if (match != null && mapInggris.containsKey(match.group(0))) {
          return mapInggris[match.group(0)]!;
        }

        // Kasus 2: label berupa tanggal ISO seperti "2026-07-10"
        final dt = DateTime.tryParse(raw);
        if (dt != null) {
          return hariSingkat[dt.weekday - 1];
        }

        return raw;
      case TrafficMode.bulanan:
        const bulan = [
          'Jan',
          'Feb',
          'Mar',
          'Apr',
          'Mei',
          'Jun',
          'Jul',
          'Ags',
          'Sep',
          'Okt',
          'Nov',
          'Des'
        ];
        final parts = raw.split('-');
        if (parts.length == 2) {
          final m = int.tryParse(parts[1]) ?? 1;
          return bulan[(m - 1).clamp(0, 11)];
        }
        return raw;
      case TrafficMode.semester:
      case TrafficMode.tahunan:
        return raw;
    }
  }

  double _bottomInterval() {
    if (_points.length <= 12) return 1;
    return (_points.length / 12).ceilToDouble();
  }

  @override
  Widget build(BuildContext context) {
    final maxVal = _points.isEmpty
        ? 0
        : _points
            .expand((p) => [p.presensi, p.tegur, p.panggil])
            .fold<int>(0, (a, b) => a > b ? a : b);
    final maxY = maxVal == 0 ? 10.0 : (maxVal * 1.2) + 1;

    // Lebar batang menyesuaikan jumlah titik data supaya tidak
    // terlalu rapat ketika datanya banyak (mis. tahunan/bulanan).
    final barWidth = _points.length <= 7
        ? 10.0
        : _points.length <= 14
            ? 6.0
            : 3.0;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: SC.shadow(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              const Text('Traffic Siswa',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E3A8A))),
              _ModeSelector(mode: _mode, onChanged: _changeMode),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 260,
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _points.isEmpty
                    ? const Center(
                        child: Text('Belum ada data traffic',
                            style: TextStyle(color: SC.textSub)))
                    : BarChart(
                        BarChartData(
                          minY: 0,
                          maxY: maxY,
                          alignment: BarChartAlignment.spaceAround,
                          gridData: const FlGridData(
                              show: true, drawVerticalLine: false),
                          borderData: FlBorderData(show: false),
                          titlesData: FlTitlesData(
                            rightTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                            topTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 32,
                                getTitlesWidget: (v, meta) => Text(
                                  v.toInt().toString(),
                                  style: const TextStyle(
                                      fontSize: 10, color: SC.textSub),
                                ),
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 28,
                                interval: _bottomInterval(),
                                getTitlesWidget: (v, meta) {
                                  final i = v.toInt();
                                  if (i < 0 || i >= _points.length) {
                                    return const SizedBox.shrink();
                                  }
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      _shortLabel(_points[i].label),
                                      style: const TextStyle(
                                          fontSize: 10, color: SC.textSub),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          barTouchData: BarTouchData(
                            touchTooltipData: BarTouchTooltipData(
                              getTooltipItem:
                                  (group, groupIndex, rod, rodIndex) {
                                const names = ['Hadir', 'Tegur', 'Panggil'];
                                return BarTooltipItem(
                                  '${names[rodIndex]}: ${rod.toY.toInt()}',
                                  const TextStyle(
                                      color: Colors.white, fontSize: 11),
                                );
                              },
                            ),
                          ),
                          barGroups: [
                            for (var i = 0; i < _points.length; i++)
                              BarChartGroupData(
                                x: i,
                                barRods: [
                                  BarChartRodData(
                                    toY: _points[i].presensi.toDouble(),
                                    color: SC.presensiGreen,
                                    width: barWidth,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                  BarChartRodData(
                                    toY: _points[i].tegur.toDouble(),
                                    color: SC.tegurRed,
                                    width: barWidth,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                  BarChartRodData(
                                    toY: _points[i].panggil.toDouble(),
                                    color: SC.panggilBlue,
                                    width: barWidth,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
          ),
          const SizedBox(height: 12),
          const Row(
            children: [
              _Dot(SC.presensiGreen),
              SizedBox(width: 6),
              Text('Hadir', style: TextStyle(fontSize: 12, color: SC.textSub)),
              SizedBox(width: 16),
              _Dot(SC.tegurRed),
              SizedBox(width: 6),
              Text('Tegur', style: TextStyle(fontSize: 12, color: SC.textSub)),
              SizedBox(width: 16),
              _Dot(SC.panggilBlue),
              SizedBox(width: 6),
              Text('Panggil',
                  style: TextStyle(fontSize: 12, color: SC.textSub)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  final Color color;
  const _Dot(this.color);
  @override
  Widget build(BuildContext context) => Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
}

class _ModeSelector extends StatelessWidget {
  final TrafficMode mode;
  final ValueChanged<TrafficMode> onChanged;
  const _ModeSelector({required this.mode, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      children: TrafficMode.values.map((m) {
        final active = m == mode;
        return GestureDetector(
          onTap: () => onChanged(m),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: active ? SC.sidebarTop : SC.bgTop,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              m.label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: active ? Colors.white : SC.textSub,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
