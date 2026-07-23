// lib/screens/edit_profil_screen.dart
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../utils/colors.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';

class EditProfilDialog extends StatefulWidget {
  const EditProfilDialog({super.key});
  @override
  State<EditProfilDialog> createState() => _EditProfilDialogState();
}

class _EditProfilDialogState extends State<EditProfilDialog> {
  final _namaCtrl = TextEditingController();
  final _passLamaCtrl = TextEditingController();
  final _passBaru1Ctrl = TextEditingController();
  final _passBaru2Ctrl = TextEditingController();

  bool _obscureLama = true;
  bool _obscureBaru1 = true;
  bool _obscureBaru2 = true;
  bool _loadingPass = false;
  bool _loadingFoto = false;

  String? _errorNama;
  String? _errorPass;
  String? _successPass;

  String? _fotoPath;

  // ⚠️ Kalau domain Railway berubah lagi, cukup update baris ini saja.
  static const String _fotoBaseUrl =
      'https://sora-backend-production-8340.up.railway.app/';

  @override
  void initState() {
    super.initState();
    final user = AuthService.instance.currentUser;
    _namaCtrl.text = user?.namaDisplay ?? '';
    _fotoPath = user?.fotoPath;
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _passLamaCtrl.dispose();
    _passBaru1Ctrl.dispose();
    _passBaru2Ctrl.dispose();
    super.dispose();
  }

  // Gabungin base URL domain sekarang + path relatif dari backend.
  // Kalau data lama masih full URL (http...), langsung dipakai apa adanya.
  String _getFotoUrl(String? foto) {
    if (foto == null || foto.isEmpty) return '';
    if (foto.startsWith('http')) return foto;
    return '$_fotoBaseUrl$foto';
  }

  Future<void> _pickFoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 400,
      maxHeight: 400,
      imageQuality: 80,
    );
    if (picked == null) return;

    setState(() => _loadingFoto = true);

    try {
      final bytes = await picked.readAsBytes();
      final res = await ApiService.instance.uploadFoto(bytes, picked.name);

      if (res['status'] == 200) {
        final fullUrl = _getFotoUrl(res['data']?['foto']);

        // PENTING: tunggu sampai BENAR-BENAR selesai sebelum lanjut.
        await AuthService.instance.updateFoto(fullUrl);

        // ✅ DEBUG: verifikasi langsung apakah currentUser.fotoPath
        // sudah ter-update setelah updateFoto() selesai.
        final cekSekarang = AuthService.instance.currentUser?.fotoPath;
        final tersimpanBenar = cekSekarang == fullUrl;

        setState(() {
          _fotoPath = fullUrl;
          _loadingFoto = false;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
              tersimpanBenar
                  ? '✅ DEBUG: currentUser.fotoPath berhasil ter-update!'
                  : '❌ DEBUG: currentUser.fotoPath GAGAL ter-update! '
                      'Nilai sekarang: $cekSekarang',
            ),
            backgroundColor: tersimpanBenar ? SC.presensiGreen : SC.tegurRed,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
          ));
        }
      } else {
        setState(() => _loadingFoto = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                res['data']?['message'] ?? res['error'] ?? 'Gagal upload foto'),
            backgroundColor: SC.tegurRed,
            behavior: SnackBarBehavior.floating,
          ));
        }
      }
    } catch (e) {
      setState(() => _loadingFoto = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Terjadi kesalahan koneksi: $e'),
          backgroundColor: SC.tegurRed,
          behavior: SnackBarBehavior.floating,
        ));
      }
    }
  }

  Widget _buildFotoWidget(dynamic user) {
    if (_fotoPath != null && _fotoPath!.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          _fotoPath!,
          fit: BoxFit.cover,
          width: 90,
          height: 90,
          errorBuilder: (_, __, ___) => _defaultAvatar(user),
        ),
      );
    }
    return _defaultAvatar(user);
  }

  Widget _defaultAvatar(dynamic user) {
    return Center(
      child: Text(
        user?.initials ?? 'G',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 28,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Future<void> _simpanNama() async {
    final nama = _namaCtrl.text.trim();
    if (nama.isEmpty) {
      setState(() => _errorNama = 'Nama tidak boleh kosong.');
      return;
    }

    try {
      final res = await ApiService.instance.updateProfil(nama: nama);

      if (res['status'] == 200) {
        await AuthService.instance.updateNama(nama);
        if (!mounted) return;
        setState(() => _errorNama = null);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Row(children: [
            Icon(Icons.check_circle_rounded, color: Colors.white, size: 16),
            SizedBox(width: 8),
            Text('Nama berhasil diperbarui!',
                style: TextStyle(fontWeight: FontWeight.w600)),
          ]),
          backgroundColor: SC.presensiGreen,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          duration: const Duration(seconds: 2),
        ));
      } else {
        setState(
            () => _errorNama = res['data']?['message'] ?? 'Gagal update nama.');
      }
    } catch (e) {
      setState(() => _errorNama = 'Terjadi kesalahan koneksi.');
    }
  }

  Future<void> _ubahPassword() async {
    setState(() {
      _errorPass = null;
      _successPass = null;
    });

    final lama = _passLamaCtrl.text;
    final baru1 = _passBaru1Ctrl.text;
    final baru2 = _passBaru2Ctrl.text;

    if (lama.isEmpty || baru1.isEmpty || baru2.isEmpty) {
      setState(() => _errorPass = 'Semua field password wajib diisi.');
      return;
    }
    if (baru1 != baru2) {
      setState(() => _errorPass = 'Password baru tidak cocok.');
      return;
    }
    if (baru1.length < 4) {
      setState(() => _errorPass = 'Password baru minimal 4 karakter.');
      return;
    }

    setState(() => _loadingPass = true);

    try {
      final user = AuthService.instance.currentUser;
      final res = await ApiService.instance.updatePassword(
        identifier: user?.nipKelas ?? '',
        passwordLama: lama,
        passwordBaru: baru1,
        role: user?.role.toLowerCase() ?? 'guru',
      );

      if (res['status'] == 200) {
        _passLamaCtrl.clear();
        _passBaru1Ctrl.clear();
        _passBaru2Ctrl.clear();
        setState(() {
          _successPass = 'Password berhasil diubah!';
          _loadingPass = false;
        });
      } else {
        final msg = res['data']?['message'] ?? 'Gagal mengubah password.';
        setState(() {
          _errorPass = msg;
          _loadingPass = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorPass = 'Terjadi kesalahan koneksi.';
        _loadingPass = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.currentUser;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        width: 480,
        padding: const EdgeInsets.all(28),
        child: SingleChildScrollView(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                          gradient: const LinearGradient(
                              colors: [SC.sidebarTop, SC.sidebarBottom],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight),
                          borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.person_rounded,
                          color: Colors.white, size: 22)),
                  const SizedBox(width: 12),
                  const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Edit Profil',
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: SC.textDark)),
                        Text('Perbarui data diri Anda',
                            style: TextStyle(fontSize: 11, color: SC.textSub)),
                      ]),
                  const Spacer(),
                  IconButton(
                      onPressed: () {
                        // ✅ DEBUG: pastikan baris ini benar-benar tereksekusi
                        // dan currentUser.fotoPath sudah benar SAAT tombol X ditekan.
                        debugPrintFotoPath();
                        Navigator.pop(context, true);
                      },
                      icon: const Icon(Icons.close_rounded, color: SC.textSub)),
                ]),
                const SizedBox(height: 20),
                const Divider(color: SC.sidebarBorder),
                const SizedBox(height: 16),
                const Text('Foto Profil',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: SC.textDark)),
                const SizedBox(height: 10),
                Center(
                    child: Column(children: [
                  GestureDetector(
                    onTap: _loadingFoto ? null : _pickFoto,
                    child: Stack(alignment: Alignment.bottomRight, children: [
                      Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                                colors: [SC.sidebarTop, SC.sidebarBottom],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight),
                            border: Border.all(
                                color: SC.sidebarTop.withValues(alpha: 0.3),
                                width: 3)),
                        child: _loadingFoto
                            ? const Center(
                                child: SizedBox(
                                  width: 28,
                                  height: 28,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white),
                                ),
                              )
                            : _buildFotoWidget(user),
                      ),
                      if (!_loadingFoto)
                        Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                                color: SC.sidebarTop,
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 2)),
                            child: const Icon(Icons.camera_alt_rounded,
                                color: Colors.white, size: 13)),
                    ]),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _loadingFoto ? null : _pickFoto,
                    icon: const Icon(Icons.photo_library_outlined, size: 16),
                    label: Text(
                        _loadingFoto ? 'Mengupload...' : 'Pilih dari Galeri',
                        style: const TextStyle(fontSize: 12)),
                    style: TextButton.styleFrom(foregroundColor: SC.sidebarTop),
                  ),
                  // ✅ DEBUG: tampilkan nilai fotoPath yang lagi tersimpan di
                  // AuthService.currentUser secara real-time di UI, supaya
                  // kelihatan tanpa perlu buka console.
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'DEBUG currentUser.fotoPath:\n'
                      '${AuthService.instance.currentUser?.fotoPath ?? "(null/kosong)"}',
                      style:
                          const TextStyle(fontSize: 9, color: Colors.black54),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ])),
                const SizedBox(height: 20),
                const Text('Nama Tampilan',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: SC.textDark)),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                      child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: _errorNama != null
                                ? SC.tegurRed
                                : SC.sidebarBorder)),
                    child: Row(children: [
                      const SizedBox(width: 12),
                      const Icon(Icons.person_outline_rounded,
                          size: 18, color: SC.sidebarTop),
                      Expanded(
                          child: TextField(
                              controller: _namaCtrl,
                              style: const TextStyle(
                                  fontSize: 13, color: SC.textDark),
                              decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  contentPadding:
                                      EdgeInsets.symmetric(horizontal: 10),
                                  isDense: true))),
                    ]),
                  )),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: _simpanNama,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: SC.sidebarTop,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        elevation: 0),
                    child: const Text('Simpan',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ]),
                if (_errorNama != null) ...[
                  const SizedBox(height: 4),
                  Text(_errorNama!,
                      style: const TextStyle(fontSize: 11, color: SC.tegurRed)),
                ],
                const SizedBox(height: 20),
                const Divider(color: SC.sidebarBorder),
                const SizedBox(height: 16),
                const Text('Ubah Kata Sandi',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: SC.textDark)),
                const SizedBox(height: 12),
                _PassField(
                    controller: _passLamaCtrl,
                    hint: 'Kata sandi lama',
                    obscure: _obscureLama,
                    onToggle: () =>
                        setState(() => _obscureLama = !_obscureLama)),
                const SizedBox(height: 8),
                _PassField(
                    controller: _passBaru1Ctrl,
                    hint: 'Kata sandi baru',
                    obscure: _obscureBaru1,
                    onToggle: () =>
                        setState(() => _obscureBaru1 = !_obscureBaru1)),
                const SizedBox(height: 8),
                _PassField(
                    controller: _passBaru2Ctrl,
                    hint: 'Ulangi kata sandi baru',
                    obscure: _obscureBaru2,
                    onToggle: () =>
                        setState(() => _obscureBaru2 = !_obscureBaru2)),
                if (_errorPass != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                        color: SC.tegurRed.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: SC.tegurRed.withValues(alpha: 0.3))),
                    child: Row(children: [
                      const Icon(Icons.error_outline_rounded,
                          size: 14, color: SC.tegurRed),
                      const SizedBox(width: 6),
                      Expanded(
                          child: Text(_errorPass!,
                              style: const TextStyle(
                                  fontSize: 11, color: SC.tegurRed))),
                    ]),
                  ),
                ],
                if (_successPass != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                        color: SC.presensiGreen.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: SC.presensiGreen.withValues(alpha: 0.3))),
                    child: Row(children: [
                      const Icon(Icons.check_circle_rounded,
                          size: 14, color: SC.presensiGreen),
                      const SizedBox(width: 6),
                      Text(_successPass!,
                          style: const TextStyle(
                              fontSize: 11,
                              color: SC.presensiGreen,
                              fontWeight: FontWeight.w600)),
                    ]),
                  ),
                ],
                const SizedBox(height: 12),
                SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _loadingPass ? null : _ubahPassword,
                      style: ElevatedButton.styleFrom(
                          backgroundColor: SC.panggilBlue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          elevation: 0),
                      child: _loadingPass
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Text('Ubah Kata Sandi',
                              style: TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.w700)),
                    )),
                const SizedBox(height: 8),
              ]),
        ),
      ),
    );
  }

  void debugPrintFotoPath() {
    // ignore: avoid_print
    print(
        '🔍 [EditProfilDialog X ditekan] currentUser.fotoPath = ${AuthService.instance.currentUser?.fotoPath}');
  }
}

class _PassField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final bool obscure;
  final VoidCallback onToggle;
  const _PassField(
      {required this.controller,
      required this.hint,
      required this.obscure,
      required this.onToggle});
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: SC.sidebarBorder)),
      child: Row(children: [
        const SizedBox(width: 12),
        const Icon(Icons.lock_outline_rounded, size: 16, color: SC.sidebarTop),
        Expanded(
            child: TextField(
                controller: controller,
                obscureText: obscure,
                style: const TextStyle(fontSize: 13, color: SC.textDark),
                decoration: InputDecoration(
                    hintText: hint,
                    hintStyle:
                        const TextStyle(fontSize: 12, color: SC.textLight),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                    isDense: true))),
        IconButton(
            onPressed: onToggle,
            icon: Icon(
                obscure
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 16,
                color: SC.textSub),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36)),
      ]),
    );
  }
}
