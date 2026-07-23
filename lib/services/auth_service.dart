// lib/services/auth_service.dart
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';

class AuthUser {
  final String displayName;
  final String role;
  final String email;
  final int? kelasAkses;
  final String nipKelas;
  final String? nisAnak;
  final int? guruId;

  String namaDisplay;
  String? fotoPath;

  AuthUser({
    required this.displayName,
    required this.role,
    this.email = '',
    this.kelasAkses,
    this.nipKelas = '',
    this.nisAnak,
    this.guruId,
    String? namaDisplay,
    this.fotoPath,
  }) : namaDisplay = namaDisplay ?? displayName;

  String get initials {
    final p = namaDisplay.trim().split(' ');
    if (p.length >= 2) return '${p[0][0]}${p[1][0]}'.toUpperCase();
    return p[0].isNotEmpty ? p[0][0].toUpperCase() : 'U';
  }

  bool canAccessKelas(String namaKelas) {
    if (kelasAkses == null) return true;
    final num = int.tryParse(namaKelas.replaceAll('Kelas ', '').trim());
    return num == kelasAkses;
  }

  Map<String, dynamic> toJson() => {
        'displayName': displayName,
        'role': role,
        'email': email,
        'kelasAkses': kelasAkses,
        'nipKelas': nipKelas,
        'nisAnak': nisAnak,
        'guruId': guruId,
        'namaDisplay': namaDisplay,
        'fotoPath': fotoPath,
      };

  factory AuthUser.fromJson(Map<String, dynamic> j) => AuthUser(
        displayName: j['displayName'] ?? '',
        role: j['role'] ?? '',
        email: j['email'] ?? '',
        kelasAkses: j['kelasAkses'],
        nipKelas: j['nipKelas'] ?? '',
        nisAnak: j['nisAnak'],
        guruId: j['guruId'],
        namaDisplay: j['namaDisplay'],
        fotoPath: j['fotoPath'],
      );

  @override
  String toString() =>
      'AuthUser(nipKelas: $nipKelas, namaDisplay: $namaDisplay, fotoPath: $fotoPath)';
}

// ✅ FIX UTAMA: AuthService sekarang ChangeNotifier. Setiap kali currentUser
// berubah (login, updateNama, updateFoto, logout), notifyListeners() dipanggil.
// Widget manapun (termasuk sidebar) yang "listen" ke sini lewat
// ListenableBuilder akan OTOMATIS rebuild — tidak perlu lagi bergantung pada
// nilai return dari showDialog() atau setState() manual yang gampang kelewat
// (misal kalau dialog ditutup dengan klik di luar / barrier, bukan tombol X).
class AuthService extends ChangeNotifier {
  AuthService._();
  static final instance = AuthService._();

  AuthUser? currentUser;

  Future<void> _saveSession(AuthUser user, String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('sora_user', jsonEncode(user.toJson()));
    await prefs.setString('sora_token', token);
  }

  Future<void> _clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('sora_user');
    await prefs.remove('sora_token');
  }

  Future<bool> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final userStr = prefs.getString('sora_user');
    final token = prefs.getString('sora_token');
    if (userStr != null && token != null) {
      try {
        currentUser = AuthUser.fromJson(jsonDecode(userStr));
        ApiService.instance.setToken(token);
        notifyListeners();
        return true;
      } catch (_) {
        await _clearSession();
      }
    }
    return false;
  }

  bool get isLoggedIn => currentUser != null;

  Future<String?> _getSavedNama(String identifier) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('sora_nama_${_normalize(identifier)}');
  }

  Future<void> _setSavedNama(String identifier, String nama) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('sora_nama_${_normalize(identifier)}', nama);
  }

  String _normalize(String identifier) => identifier.trim().toLowerCase();

  Future<String?> _getSavedFoto(String identifier) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('sora_foto_${_normalize(identifier)}');
  }

  Future<void> _setSavedFoto(String identifier, String? fotoPath) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'sora_foto_${_normalize(identifier)}';
    if (fotoPath == null || fotoPath.isEmpty) {
      await prefs.remove(key);
    } else {
      await prefs.setString(key, fotoPath);
    }
  }

  String _identifierFor(AuthUser user) {
    return user.nipKelas.isNotEmpty
        ? user.nipKelas
        : (user.nisAnak ?? user.email);
  }

  String? _resolveFotoUrl(dynamic rawFoto) {
    if (rawFoto == null) return null;
    final raw = rawFoto.toString();
    if (raw.isEmpty) return null;
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    const base = 'https://sora-backend-production-8340.up.railway.app';
    final cleanPath = raw.startsWith('/') ? raw : '/$raw';
    return '$base$cleanPath';
  }

  Future<String?> loginGuru({
    required String nipKelas,
    required String password,
    required int kelasAkses,
  }) async {
    if (nipKelas.isEmpty || password.isEmpty) {
      return 'Field tidak boleh kosong.';
    }
    try {
      final res = await ApiService.instance.login(
        identifier: nipKelas,
        password: password,
        role: 'guru',
      );
      if (res['status'] != 200) return res['data']['message'] ?? 'Login gagal.';
      final data = res['data'];
      final token = data['token'];
      final userData = data['data'];
      final namaBackend = userData?['nama'] ?? 'Guru';

      final fotoBackend = _resolveFotoUrl(userData?['foto']);
      final fotoLocal = await _getSavedFoto(nipKelas);
      final fotoFinal = fotoBackend ?? fotoLocal;

      final namaCustom = await _getSavedNama(nipKelas);
      final user = AuthUser(
        displayName: namaBackend,
        role: 'Guru',
        kelasAkses: kelasAkses,
        nipKelas: nipKelas,
        guruId: userData?['id'],
        namaDisplay: namaCustom ?? namaBackend,
        fotoPath: fotoFinal,
      );
      currentUser = user;
      if (fotoBackend != null) {
        await _setSavedFoto(nipKelas, fotoBackend);
      }
      await _saveSession(user, token);
      notifyListeners();
      return null;
    } catch (e) {
      return 'Terjadi kesalahan koneksi.';
    }
  }

  Future<String?> loginOrangTua({
    required String nis,
    required String password,
  }) async {
    if (nis.isEmpty || password.isEmpty) return 'Field tidak boleh kosong.';
    try {
      final res = await ApiService.instance.login(
        identifier: nis,
        password: password,
        role: 'orangtua',
      );
      if (res['status'] != 200) return res['data']['message'] ?? 'Login gagal.';
      final data = res['data'];
      final token = data['token'];
      final userData = data['data'];
      final namaBackend = userData?['nama'] ?? 'Orang Tua';

      final fotoBackend = _resolveFotoUrl(userData?['foto']);
      final fotoLocal = await _getSavedFoto(nis);
      final fotoFinal = fotoBackend ?? fotoLocal;

      final namaCustom = await _getSavedNama(nis);
      final user = AuthUser(
        displayName: namaBackend,
        role: 'Orang Tua',
        nisAnak: nis,
        namaDisplay: namaCustom ?? namaBackend,
        fotoPath: fotoFinal,
      );
      currentUser = user;
      if (fotoBackend != null) {
        await _setSavedFoto(nis, fotoBackend);
      }
      await _saveSession(user, token);
      notifyListeners();
      return null;
    } catch (e) {
      return 'Terjadi kesalahan koneksi.';
    }
  }

  Future<String?> loginAdmin({
    required String email,
    required String password,
  }) async {
    if (email.isEmpty || password.isEmpty) return 'Field tidak boleh kosong.';
    try {
      final res = await ApiService.instance.login(
        identifier: email,
        password: password,
        role: 'admin',
      );
      if (res['status'] != 200) return res['data']['message'] ?? 'Login gagal.';
      final data = res['data'];
      final token = data['token'];
      final userData = data['data'];
      final namaBackend = userData?['nama'] ?? 'Administrator';

      final fotoBackend = _resolveFotoUrl(userData?['foto']);
      final fotoLocal = await _getSavedFoto(email);
      final fotoFinal = fotoBackend ?? fotoLocal;

      final namaCustom = await _getSavedNama(email);
      final user = AuthUser(
        displayName: namaBackend,
        role: 'Administrator',
        email: email,
        namaDisplay: namaCustom ?? namaBackend,
        fotoPath: fotoFinal,
      );
      currentUser = user;
      if (fotoBackend != null) {
        await _setSavedFoto(email, fotoBackend);
      }
      await _saveSession(user, token);
      notifyListeners();
      return null;
    } catch (e) {
      return 'Terjadi kesalahan koneksi.';
    }
  }

  Future<void> updateNama(String nama) async {
    final trimmed = nama.trim();
    currentUser?.namaDisplay = trimmed;

    if (currentUser != null) {
      final identifier = _identifierFor(currentUser!);
      await _setSavedNama(identifier, trimmed);

      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('sora_token') ?? '';
      await _saveSession(currentUser!, token);
    }
    notifyListeners();
  }

  Future<void> updateFoto(String? path) async {
    currentUser?.fotoPath = path;
    if (currentUser != null) {
      final identifier = _identifierFor(currentUser!);
      await _setSavedFoto(identifier, path);

      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('sora_token') ?? '';
      await _saveSession(currentUser!, token);
    }
    notifyListeners();
  }

  Future<void> logout() async {
    await ApiService.instance.logout();
    currentUser = null;
    await _clearSession();
    notifyListeners();
  }
}
