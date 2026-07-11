// lib/services/api_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/student.dart';

class ApiService {
  ApiService._();
  static final instance = ApiService._();

  static const String _baseUrl =
      'https://sora-backend-production-8340.up.railway.app/api';
  String? _token;

  void setToken(String token) => _token = token;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  // ── AUTH ──────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> login({
    required String identifier,
    required String password,
    required String role,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$_baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(
            {'identifier': identifier, 'password': password, 'role': role}),
      );
      final data = jsonDecode(res.body);
      if (res.statusCode == 200 && data['token'] != null) {
        _token = data['token'];
      }
      return {'status': res.statusCode, 'data': data};
    } catch (e) {
      return {'status': 0, 'error': 'Tidak bisa terhubung ke server'};
    }
  }

  Future<void> logout() async {
    try {
      await http.post(Uri.parse('$_baseUrl/auth/logout'), headers: _headers);
    } catch (_) {}
    _token = null;
  }

  Future<Map<String, dynamic>> updatePassword({
    required String identifier,
    required String passwordLama,
    required String passwordBaru,
    required String role,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$_baseUrl/auth/update-password'),
        headers: _headers,
        body: jsonEncode({
          'identifier': identifier,
          'password_lama': passwordLama,
          'password_baru': passwordBaru,
          'role': role
        }),
      );
      return {'status': res.statusCode, 'data': jsonDecode(res.body)};
    } catch (e) {
      return {'status': 0, 'error': 'Tidak bisa terhubung ke server'};
    }
  }

  // ── GURU ──────────────────────────────────────────────────────────────────

  // ✅ FIX: terima bytes + filename, bukan path.
  // http.MultipartFile.fromPath() butuh dart:io (tidak ada di Flutter Web),
  // jadi request gagal duluan sebelum sempat dikirim ke server.
  // fromBytes() jalan di semua platform (Web, Android, iOS, Desktop).
  Future<Map<String, dynamic>> uploadFoto(
      List<int> bytes, String filename) async {
    try {
      final url = Uri.parse('$_baseUrl/guru/upload-foto');
      final request = http.MultipartRequest('POST', url);
      if (_token != null) {
        request.headers['Authorization'] = 'Bearer $_token';
      }
      request.files.add(
        http.MultipartFile.fromBytes('foto', bytes, filename: filename),
      );
      final response = await request.send();
      final body = await response.stream.bytesToString();
      return {'status': response.statusCode, 'data': jsonDecode(body)};
    } catch (e) {
      return {'status': 0, 'error': 'Tidak bisa terhubung ke server'};
    }
  }

  Future<List<Student>> getSiswaByKelas(String namaKelas) async {
    try {
      final kelas = namaKelas.replaceAll('Kelas ', '').trim();
      final res = await http.get(
        Uri.parse('$_baseUrl/guru/siswa?kelas=$kelas'),
        headers: _headers,
      );
      final body = jsonDecode(res.body);
      final list = body is Map ? (body['data'] ?? []) : body;
      return (list as List)
          .map((e) => Student(
                id: e['id'] ?? 0,
                nama: e['nama'] ?? '',
                nis: e['nis'] ?? '',
              ))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<Map<String, dynamic>> getSiswa({String? kelas}) async {
    try {
      final url = kelas != null
          ? '$_baseUrl/guru/siswa?kelas=$kelas'
          : '$_baseUrl/guru/siswa';
      final res = await http.get(Uri.parse(url), headers: _headers);
      return {'status': res.statusCode, 'data': jsonDecode(res.body)};
    } catch (e) {
      return {'status': 0, 'error': 'Tidak bisa terhubung ke server'};
    }
  }

  Future<Map<String, dynamic>> presensi(
      {required String siswaId,
      required String mapel,
      required String tanggal,
      required int guruId}) async {
    try {
      final res = await http.post(Uri.parse('$_baseUrl/guru/presensi'),
          headers: _headers,
          body: jsonEncode({
            'siswa_id': siswaId,
            'guru_id': guruId,
            'mapel': mapel,
            'tanggal': tanggal
          }));
      return {'status': res.statusCode, 'data': jsonDecode(res.body)};
    } catch (e) {
      return {'status': 0, 'error': 'Tidak bisa terhubung ke server'};
    }
  }

  Future<Map<String, dynamic>> tegur(
      {required String siswaId,
      required String mapel,
      required String tanggal,
      required int guruId}) async {
    try {
      final res = await http.post(Uri.parse('$_baseUrl/guru/tegur'),
          headers: _headers,
          body: jsonEncode({
            'siswa_id': siswaId,
            'guru_id': guruId,
            'mapel': mapel,
            'tanggal': tanggal
          }));
      return {'status': res.statusCode, 'data': jsonDecode(res.body)};
    } catch (e) {
      return {'status': 0, 'error': 'Tidak bisa terhubung ke server'};
    }
  }

  Future<Map<String, dynamic>> panggil(
      {required String siswaId,
      required String mapel,
      required String tanggal,
      required int guruId}) async {
    try {
      final res = await http.post(Uri.parse('$_baseUrl/guru/panggil'),
          headers: _headers,
          body: jsonEncode({
            'siswa_id': siswaId,
            'guru_id': guruId,
            'mapel': mapel,
            'tanggal': tanggal
          }));
      return {'status': res.statusCode, 'data': jsonDecode(res.body)};
    } catch (e) {
      return {'status': 0, 'error': 'Tidak bisa terhubung ke server'};
    }
  }

  Future<Map<String, dynamic>> getLaporan(
      {String? tanggal, String? mapel, String? kelas}) async {
    try {
      final params = <String, String>{};
      if (tanggal != null) params['tanggal'] = tanggal;
      if (mapel != null) params['mapel'] = mapel;
      if (kelas != null) params['kelas'] = kelas;
      final uri =
          Uri.parse('$_baseUrl/guru/laporan').replace(queryParameters: params);
      final res = await http.get(uri, headers: _headers);
      return {'status': res.statusCode, 'data': jsonDecode(res.body)};
    } catch (e) {
      return {'status': 0, 'error': 'Tidak bisa terhubung ke server'};
    }
  }

  Future<Map<String, dynamic>> getLaporanRange(
      {required String dari,
      required String sampai,
      String? mapel,
      String? kelas}) async {
    try {
      final params = <String, String>{'dari': dari, 'sampai': sampai};
      if (mapel != null) params['mapel'] = mapel;
      if (kelas != null) params['kelas'] = kelas;
      final uri = Uri.parse('$_baseUrl/guru/laporan-range')
          .replace(queryParameters: params);
      final res = await http.get(uri, headers: _headers);
      return {'status': res.statusCode, 'data': jsonDecode(res.body)};
    } catch (e) {
      return {'status': 0, 'error': 'Tidak bisa terhubung ke server'};
    }
  }

  Future<Map<String, dynamic>> getChartGeneral({String? kelas}) async {
    try {
      final params = <String, String>{};
      if (kelas != null) params['kelas'] = kelas;
      final uri = Uri.parse('$_baseUrl/guru/chart-general')
          .replace(queryParameters: params);
      final res = await http.get(uri, headers: _headers);
      return {'status': res.statusCode, 'data': jsonDecode(res.body)};
    } catch (e) {
      return {'status': 0, 'error': 'Tidak bisa terhubung ke server'};
    }
  }

  Future<Map<String, dynamic>> getTraffic({
    required String mode, // 'harian' | 'bulanan' | 'semester' | 'tahunan'
    String? kelas,
    int? tahun,
    int? bulan,
  }) async {
    try {
      final params = <String, String>{'mode': mode};
      if (kelas != null) params['kelas'] = kelas;
      if (tahun != null) params['tahun'] = '$tahun';
      if (bulan != null) params['bulan'] = '$bulan';
      final uri =
          Uri.parse('$_baseUrl/guru/traffic').replace(queryParameters: params);
      final res = await http.get(uri, headers: _headers);
      return {'status': res.statusCode, 'data': jsonDecode(res.body)};
    } catch (e) {
      return {'status': 0, 'error': 'Tidak bisa terhubung ke server'};
    }
  }

  Future<Map<String, dynamic>> getChart() async {
    try {
      final res =
          await http.get(Uri.parse('$_baseUrl/guru/chart'), headers: _headers);
      return {'status': res.statusCode, 'data': jsonDecode(res.body)};
    } catch (e) {
      return {'status': 0, 'error': 'Tidak bisa terhubung ke server'};
    }
  }

  Future<Map<String, dynamic>> exportCsv(
      {String? tanggal, String? kelas}) async {
    try {
      final params = <String, String>{};
      if (tanggal != null) params['tanggal'] = tanggal;
      if (kelas != null) params['kelas'] = kelas;
      final uri = Uri.parse('$_baseUrl/guru/export-csv')
          .replace(queryParameters: params);
      final res = await http.get(uri, headers: _headers);
      return {'status': res.statusCode, 'data': res.body};
    } catch (e) {
      return {'status': 0, 'error': 'Tidak bisa terhubung ke server'};
    }
  }

  Future<Map<String, dynamic>> updateProfil({
    required String nama,
  }) async {
    try {
      final res = await http.put(
        Uri.parse('$_baseUrl/guru/profil'),
        headers: _headers,
        body: jsonEncode({'nama': nama}),
      );
      return {'status': res.statusCode, 'data': jsonDecode(res.body)};
    } catch (e) {
      return {'status': 0, 'error': 'Tidak bisa terhubung ke server'};
    }
  }

  // ── ADMIN ─────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getAllGuru() async {
    try {
      final res =
          await http.get(Uri.parse('$_baseUrl/admin/guru'), headers: _headers);
      final body = jsonDecode(res.body);
      final data = body is Map ? (body['data'] ?? body) : body;
      return {'status': res.statusCode, 'data': data};
    } catch (e) {
      return {'status': 0, 'error': 'Tidak bisa terhubung ke server'};
    }
  }

  Future<Map<String, dynamic>> tambahGuru({
    required String nip,
    required String kodeKelas,
    required String nama,
    required String password,
    int kelas = 0,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$_baseUrl/admin/guru'),
        headers: _headers,
        body: jsonEncode({
          'nip': nip,
          'kode_kelas': kodeKelas,
          'nama': nama,
          'password': password,
        }),
      );
      return {'status': res.statusCode, 'data': jsonDecode(res.body)};
    } catch (e) {
      return {'status': 0, 'error': 'Tidak bisa terhubung ke server'};
    }
  }

  Future<Map<String, dynamic>> editGuru({
    required String id,
    required String nip,
    required String kodeKelas,
    required String nama,
    required String password,
  }) async {
    try {
      final body = <String, dynamic>{
        'nip': nip,
        'kode_kelas': kodeKelas,
        'nama': nama,
      };
      if (password.isNotEmpty) body['password'] = password;
      final res = await http.put(
        Uri.parse('$_baseUrl/admin/guru/$id'),
        headers: _headers,
        body: jsonEncode(body),
      );
      return {'status': res.statusCode, 'data': jsonDecode(res.body)};
    } catch (e) {
      return {'status': 0, 'error': 'Tidak bisa terhubung ke server'};
    }
  }

  Future<Map<String, dynamic>> hapusGuru(String id) async {
    try {
      final res = await http.delete(Uri.parse('$_baseUrl/admin/guru/$id'),
          headers: _headers);
      return {'status': res.statusCode, 'data': jsonDecode(res.body)};
    } catch (e) {
      return {'status': 0, 'error': 'Tidak bisa terhubung ke server'};
    }
  }

  Future<Map<String, dynamic>> getAllOrangTua() async {
    try {
      final res = await http.get(Uri.parse('$_baseUrl/admin/orangtua'),
          headers: _headers);
      final body = jsonDecode(res.body);
      final data = body is Map ? (body['data'] ?? body) : body;
      return {'status': res.statusCode, 'data': data};
    } catch (e) {
      return {'status': 0, 'error': 'Tidak bisa terhubung ke server'};
    }
  }

  Future<Map<String, dynamic>> tambahOrangTua({
    required String nis,
    required String nama,
    required String password,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$_baseUrl/admin/orangtua'),
        headers: _headers,
        body: jsonEncode({'nis': nis, 'nama': nama, 'password': password}),
      );
      return {'status': res.statusCode, 'data': jsonDecode(res.body)};
    } catch (e) {
      return {'status': 0, 'error': 'Tidak bisa terhubung ke server'};
    }
  }

  Future<Map<String, dynamic>> editOrangTua({
    required String id,
    required String nama,
    required String password,
  }) async {
    try {
      final body = <String, dynamic>{'nama': nama};
      if (password.isNotEmpty) body['password'] = password;
      final res = await http.put(
        Uri.parse('$_baseUrl/admin/orangtua/$id'),
        headers: _headers,
        body: jsonEncode(body),
      );
      return {'status': res.statusCode, 'data': jsonDecode(res.body)};
    } catch (e) {
      return {'status': 0, 'error': 'Tidak bisa terhubung ke server'};
    }
  }

  Future<Map<String, dynamic>> hapusOrangTua(String id) async {
    try {
      final res = await http.delete(Uri.parse('$_baseUrl/admin/orangtua/$id'),
          headers: _headers);
      return {'status': res.statusCode, 'data': jsonDecode(res.body)};
    } catch (e) {
      return {'status': 0, 'error': 'Tidak bisa terhubung ke server'};
    }
  }

  Future<Map<String, dynamic>> getLaporanAdmin(
      {String? tanggal, String? kelas, String? mapel}) async {
    try {
      final params = <String, String>{};
      if (tanggal != null) params['tanggal'] = tanggal;
      if (kelas != null) params['kelas'] = kelas;
      if (mapel != null) params['mapel'] = mapel;
      final uri =
          Uri.parse('$_baseUrl/admin/laporan').replace(queryParameters: params);
      final res = await http.get(uri, headers: _headers);
      return {'status': res.statusCode, 'data': jsonDecode(res.body)};
    } catch (e) {
      return {'status': 0, 'error': 'Tidak bisa terhubung ke server'};
    }
  }

  // ── ORANG TUA ─────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getAnak({required String nis}) async {
    try {
      final res = await http.get(Uri.parse('$_baseUrl/orangtua/anak?nis=$nis'),
          headers: _headers);
      return {'status': res.statusCode, 'data': jsonDecode(res.body)};
    } catch (e) {
      return {'status': 0, 'error': 'Tidak bisa terhubung ke server'};
    }
  }

  Future<Map<String, dynamic>> getRiwayat({required String nis}) async {
    try {
      final res = await http.get(
          Uri.parse('$_baseUrl/orangtua/riwayat?nis=$nis'),
          headers: _headers);
      return {'status': res.statusCode, 'data': jsonDecode(res.body)};
    } catch (e) {
      return {'status': 0, 'error': 'Tidak bisa terhubung ke server'};
    }
  }

  Future<Map<String, dynamic>> getRiwayatOrtu({required String nis}) =>
      getRiwayat(nis: nis);
}
