import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/student.dart';

// Web-only imports
// ignore: avoid_web_libraries_in_flutter
import 'pdf_service_web.dart' if (dart.library.io) 'pdf_service_mobile.dart'
    as platform;

class PdfService {
  PdfService._();
  static final instance = PdfService._();

  Future<pw.Document> buildLaporanPdf({
    required List<DailyRecord> records,
    required String label,
    required String tanggal,
    required int totalSiswa,
    required int totalHadir,
    required int totalTegur,
    required int totalPanggil,
  }) async {
    final pdf = pw.Document();
    final rows = <_PdfRow>[];
    for (final rec in records) {
      for (final s in rec.records) {
        rows.add(_PdfRow(rec.namaKelas, rec.mapel, s));
      }
    }

    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.all(24),
      build: (ctx) => [
        pw.Container(
          padding: const pw.EdgeInsets.all(12),
          decoration: const pw.BoxDecoration(
            color: PdfColor(0.23, 0.51, 0.96),
            borderRadius: pw.BorderRadius.all(pw.Radius.circular(8)),
          ),
          child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('LAPORAN HARIAN SoRA - SLBN CICENDO',
                    style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 4),
                pw.Text('Filter: $label | Tanggal: $tanggal',
                    style: pw.TextStyle(
                        color: PdfColors.white.shade(0.7), fontSize: 10)),
                pw.Text(
                    'Dibuat: ${DateFormat('dd MMM yyyy HH:mm').format(DateTime.now())}',
                    style: pw.TextStyle(
                        color: PdfColors.white.shade(0.7), fontSize: 10)),
              ]),
        ),
        pw.SizedBox(height: 16),
        pw.Row(children: [
          _statBox('Total Siswa', '$totalSiswa', PdfColors.blue700),
          pw.SizedBox(width: 8),
          _statBox('Total Hadir', '$totalHadir', PdfColors.green700),
          pw.SizedBox(width: 8),
          _statBox('Total Tegur', '$totalTegur', PdfColors.red700),
          pw.SizedBox(width: 8),
          _statBox('Total Panggil', '$totalPanggil', PdfColors.indigo700),
        ]),
        pw.SizedBox(height: 16),
        if (rows.isEmpty)
          pw.Center(child: pw.Text('Tidak ada data.'))
        else
          pw.TableHelper.fromTextArray(
            headers: [
              'No',
              'Kelas',
              'Mata Pelajaran',
              'Nama Siswa',
              'NIS',
              'Presensi',
              'Tegur',
              'Panggil'
            ],
            headerStyle: pw.TextStyle(
                color: PdfColors.white,
                fontWeight: pw.FontWeight.bold,
                fontSize: 10),
            headerDecoration:
                const pw.BoxDecoration(color: PdfColor(0.12, 0.23, 0.54)),
            cellStyle: const pw.TextStyle(fontSize: 9),
            oddRowDecoration:
                const pw.BoxDecoration(color: PdfColor(0.96, 0.97, 0.99)),
            data: List.generate(rows.length, (i) {
              final r = rows[i];
              return [
                '${i + 1}',
                r.kelas,
                r.mapel,
                r.record.nama,
                r.record.nis,
                r.record.presensi,
                r.record.tegurCount > 0 ? '${r.record.tegurCount}x' : '-',
                r.record.panggilCount > 0 ? '${r.record.panggilCount}x' : '-'
              ];
            }),
          ),
      ],
    ));
    return pdf;
  }

  Future<pw.Document> buildLaporanPdfRange({
    required List<DailyRecord> records,
    required String label,
    required String dariStr,
    required String sampaiStr,
  }) async {
    final pdf = pw.Document();

    final Map<String, List<DailyRecord>> byTanggal = {};
    for (final r in records) {
      byTanggal.putIfAbsent(r.tanggal, () => []).add(r);
    }
    final tanggalList = byTanggal.keys.toList()..sort();

    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.all(24),
      header: (ctx) => ctx.pageNumber == 1
          ? pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: const pw.BoxDecoration(
                color: PdfColor(0.23, 0.51, 0.96),
                borderRadius: pw.BorderRadius.all(pw.Radius.circular(8)),
              ),
              child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('LAPORAN SoRA - SLBN CICENDO',
                        style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 16,
                            fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 4),
                    pw.Text('Filter: $label | Rentang: $dariStr - $sampaiStr',
                        style: pw.TextStyle(
                            color: PdfColors.white.shade(0.7), fontSize: 10)),
                    pw.Text(
                        'Dibuat: ${DateFormat('dd MMM yyyy HH:mm').format(DateTime.now())}',
                        style: pw.TextStyle(
                            color: PdfColors.white.shade(0.7), fontSize: 10)),
                  ]),
            )
          : pw.SizedBox(),
      build: (ctx) {
        if (tanggalList.isEmpty) {
          return [
            pw.Center(child: pw.Text('Tidak ada data pada rentang ini.'))
          ];
        }

        final widgets = <pw.Widget>[];
        widgets.add(pw.SizedBox(height: 12));

        for (final tgl in tanggalList) {
          final dayRecords = byTanggal[tgl]!;
          final rows = <_PdfRow>[];
          for (final rec in dayRecords) {
            for (final s in rec.records) {
              rows.add(_PdfRow(rec.namaKelas, rec.mapel, s));
            }
          }
          final dayHadir =
              rows.where((r) => r.record.presensi == 'Hadir').length;
          final dayTegur = rows.fold(0, (s, r) => s + r.record.tegurCount);
          final dayPanggil = rows.fold(0, (s, r) => s + r.record.panggilCount);

          final formattedDate =
              DateFormat('EEEE, d MMM yyyy').format(DateTime.parse(tgl));

          widgets.add(pw.Container(
            padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 10),
            margin: const pw.EdgeInsets.only(bottom: 8),
            decoration: const pw.BoxDecoration(
                color: PdfColor(0.12, 0.23, 0.54),
                borderRadius: pw.BorderRadius.all(pw.Radius.circular(6))),
            child: pw.Text(formattedDate,
                style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold)),
          ));

          widgets.add(pw.Row(children: [
            _statBox('Total Siswa', '${rows.length}', PdfColors.blue700),
            pw.SizedBox(width: 8),
            _statBox('Hadir', '$dayHadir', PdfColors.green700),
            pw.SizedBox(width: 8),
            _statBox('Tegur', '$dayTegur', PdfColors.red700),
            pw.SizedBox(width: 8),
            _statBox('Panggil', '$dayPanggil', PdfColors.indigo700),
          ]));
          widgets.add(pw.SizedBox(height: 8));

          if (rows.isEmpty) {
            widgets.add(pw.Center(child: pw.Text('Tidak ada data.')));
          } else {
            widgets.add(pw.TableHelper.fromTextArray(
              headers: [
                'No',
                'Kelas',
                'Mata Pelajaran',
                'Nama Siswa',
                'NIS',
                'Presensi',
                'Tegur',
                'Panggil'
              ],
              headerStyle: pw.TextStyle(
                  color: PdfColors.white,
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 10),
              headerDecoration:
                  const pw.BoxDecoration(color: PdfColor(0.12, 0.23, 0.54)),
              cellStyle: const pw.TextStyle(fontSize: 9),
              oddRowDecoration:
                  const pw.BoxDecoration(color: PdfColor(0.96, 0.97, 0.99)),
              data: List.generate(rows.length, (i) {
                final r = rows[i];
                return [
                  '${i + 1}',
                  r.kelas,
                  r.mapel,
                  r.record.nama,
                  r.record.nis,
                  r.record.presensi,
                  r.record.tegurCount > 0 ? '${r.record.tegurCount}x' : '-',
                  r.record.panggilCount > 0 ? '${r.record.panggilCount}x' : '-'
                ];
              }),
            ));
          }

          widgets.add(pw.SizedBox(height: 20));
        }

        return widgets;
      },
    ));
    return pdf;
  }

  Future<String?> savePdf(pw.Document pdf, String fileName) async {
    try {
      final bytes = await pdf.save();
      return await platform.savePdfPlatform(bytes, '$fileName.pdf');
    } catch (e) {
      return null;
    }
  }

  Future<void> previewPdf(pw.Document pdf, String title) async {
    try {
      final bytes = await pdf.save();
      await platform.savePdfPlatform(bytes, '$title.pdf');
    } catch (e) {
      // handle error
    }
  }

  pw.Widget _statBox(String label, String value, PdfColor color) => pw.Expanded(
          child: pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: color),
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
        ),
        child: pw
            .Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text(value,
              style: pw.TextStyle(
                  fontSize: 16, fontWeight: pw.FontWeight.bold, color: color)),
          pw.Text(label,
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
        ]),
      ));
}

class _PdfRow {
  final String kelas, mapel;
  final StudentRecord record;
  _PdfRow(this.kelas, this.mapel, this.record);
}
