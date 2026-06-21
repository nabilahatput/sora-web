// lib/models/student.dart
import 'package:flutter/material.dart';
import '../utils/colors.dart';

// ─── Live mutable student ─────────────────────────────────────────────────────

class Student {
  final int id;
  final String nama;
  final String nis;
  final String espIp;
  String presensi;
  int tegurCount;
  int panggilCount;
  bool isSelected;

  Student({
    required this.id,
    required this.nama,
    required this.nis,
    this.espIp='',
    this.presensi = 'Belum',
    this.tegurCount = 0,
    this.panggilCount = 0,
    this.isSelected = false,
  });

  String get initials {
    final p = nama.trim().split(' ');
    return p.length >= 2
        ? '${p[0][0]}${p[1][0]}'.toUpperCase()
        : p[0][0].toUpperCase();
  }

  static const _palette = [
    Color(0xFF1976D2),
    Color(0xFF388E3C),
    Color(0xFFF57C00),
    Color(0xFF7B1FA2),
    Color(0xFFD32F2F),
    Color(0xFF0097A7),
    Color(0xFF5D4037),
    Color(0xFF455A64),
  ];
  Color avatarColor(int index) => _palette[index % _palette.length];

  Color get presensiColor {
    switch (presensi) {
      case 'Hadir':
        return SC.green;
      case 'Tidak Hadir':
        return SC.red;
      default:
        return SC.textLight;
    }
  }
}

// ─── Immutable snapshot for report ───────────────────────────────────────────

class StudentRecord {
  final String nama, nis, presensi;
  final int tegurCount, panggilCount;
  const StudentRecord({
    required this.nama,
    required this.nis,
    required this.presensi,
    required this.tegurCount,
    required this.panggilCount,
  });

  factory StudentRecord.fromJson(Map<String, dynamic> j) => StudentRecord(
        nama: j['nama'] ?? '',
        nis: j['nis'] ?? '',
        presensi: j['presensi'] ?? 'Belum',
        // int.tryParse untuk handle kalau backend kirim angka sebagai string
        tegurCount: int.tryParse('${j['tegurCount'] ?? 0}') ?? 0,
        panggilCount: int.tryParse('${j['panggilCount'] ?? 0}') ?? 0,
      );
}

// ─── Daily record ─────────────────────────────────────────────────────────────

class DailyRecord {
  final String tanggal; // 'YYYY-MM-DD'
  final String mapel;
  final String namaKelas;
  final List<StudentRecord> records;

  DailyRecord({
    required this.tanggal,
    required this.mapel,
    required this.namaKelas,
    required this.records,
  });

  factory DailyRecord.fromJson(Map<String, dynamic> j) => DailyRecord(
        tanggal: j['tanggal'] ?? '',
        mapel: j['mapel'] ?? '',
        namaKelas: j['nama_kelas'] ?? j['namaKelas'] ?? '',
        records: (j['records'] as List? ?? [])
            .map((e) => StudentRecord.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

// ─── In-memory database ───────────────────────────────────────────────────────

class SoraDatabase {
  SoraDatabase._();
  static final instance = SoraDatabase._();
  final Map<String, DailyRecord> _data = {};

  String _key(String t, String m, String k) => '$t|$m|$k';

  void save(DailyRecord r) => _data[_key(r.tanggal, r.mapel, r.namaKelas)] = r;

  DailyRecord? get(String t, String m, String k) => _data[_key(t, m, k)];

  List<DailyRecord> filter({
    String? tanggal,
    String? mapel,
    String? kelas,
  }) {
    final list = _data.values.where((r) {
      if (tanggal != null && r.tanggal != tanggal) return false;
      if (mapel != null && mapel != 'Semua' && r.mapel != mapel) return false;
      if (kelas != null && kelas != 'Semua' && r.namaKelas != kelas) {
        return false;
      }
      return true;
    }).toList();

    list.sort((a, b) => a.tanggal.compareTo(b.tanggal));
    return list;
  }
}
