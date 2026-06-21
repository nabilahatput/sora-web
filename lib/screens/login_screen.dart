// lib/screens/login_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/colors.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import 'home_screen.dart';
import 'ortu_screen.dart';
import 'admin_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  String _role = 'Guru';

  final _nipKelasCtrl = TextEditingController();
  final _nisCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  bool _obscure = true;
  bool _loading = false;
  String? _error;

  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _nipKelasCtrl.dispose();
    _nisCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  int? _getKelasFromNip(String nipKelas) {
    if (nipKelas.isEmpty) return null;
    final lastChar = nipKelas[nipKelas.length - 1];
    final kelasNum = int.tryParse(lastChar);
    if (kelasNum == null || kelasNum < 1 || kelasNum > 6) return null;
    return kelasNum;
  }

  Future<void> _doLogin() async {
    setState(() {
      _error = null;
      _loading = true;
    });

    try {
      String backendRole;
      String identifier;

      switch (_role) {
        case 'Guru':
          final nipKelas = _nipKelasCtrl.text.trim();
          final kelasAkses = _getKelasFromNip(nipKelas);
          if (kelasAkses == null) {
            setState(() {
              _loading = false;
              _error = 'Digit terakhir NIP harus 1-6 (nomor kelas).';
            });
            return;
          }
          backendRole = 'guru';
          identifier = nipKelas;
          break;
        case 'Orang Tua':
          backendRole = 'orangtua';
          identifier = _nisCtrl.text.trim();
          break;
        case 'Administrator':
          backendRole = 'admin';
          identifier = _emailCtrl.text.trim();
          break;
        default:
          return;
      }

      final result = await ApiService.instance.login(
        identifier: identifier,
        password: _passCtrl.text,
        role: backendRole,
      );

      if (!mounted) return;
      setState(() => _loading = false);

      if (result['status'] == 200) {
        final data = result['data'];
        final userData = data['data'] ?? {};
        final roleFromServer = data['role'] ?? backendRole;

        int? kelasAkses;
        String? nisAnak;
        String nipKelas = '';

        if (roleFromServer == 'guru') {
          final kodeKelas = userData['kode_kelas'] ?? '';
          nipKelas = kodeKelas;
          kelasAkses = _getKelasFromNip(kodeKelas);
        } else if (roleFromServer == 'orangtua') {
          nisAnak = userData['nis'];
        }

        AuthService.instance.currentUser = AuthUser(
          displayName: userData['nama'] ?? roleFromServer,
          role: roleFromServer == 'guru'
              ? 'Guru'
              : roleFromServer == 'admin'
                  ? 'Administrator'
                  : 'Orang Tua',
          kelasAkses: kelasAkses,
          nipKelas: nipKelas,
          nisAnak: nisAnak,
          guruId: userData['id'], // ✅ fix
        );

        Widget nextScreen;
        if (roleFromServer == 'orangtua') {
          nextScreen = const OrtuScreen();
        } else if (roleFromServer == 'admin') {
          nextScreen = const AdminScreen();
        } else {
          nextScreen = const HomeScreen();
        }
        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (_) => nextScreen));
      } else {
        final msg = result['data']?['message'] ??
            result['error'] ??
            'Login gagal. Periksa kembali data Anda.';
        setState(() => _error = msg);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Tidak bisa terhubung ke server.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F8),
      body: FadeTransition(
        opacity: _fadeAnim,
        child: Center(
          child: SingleChildScrollView(
            child: Container(
              width: 460,
              padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 36),
              decoration: BoxDecoration(
                color: const Color(0xFFF4F6FB),
                borderRadius: BorderRadius.circular(20),
                boxShadow: SC.shadow(opacity: 0.12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Welcome to SoRA',
                      style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          fontStyle: FontStyle.italic,
                          color: SC.textDark)),
                  const SizedBox(height: 20),
                  Center(
                      child: SizedBox(
                    height: 130,
                    child: Image.asset('assets/images/logo_sora.jpg',
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const _FallbackLogo()),
                  )),
                  const SizedBox(height: 24),
                  const _Label('Masuk sebagai'),
                  const SizedBox(height: 6),
                  _RoleDropdown(
                      value: _role,
                      onChanged: (v) => setState(() {
                            _role = v!;
                            _error = null;
                          })),
                  const SizedBox(height: 14),
                  ..._buildRoleFields(),
                  const SizedBox(height: 14),
                  const _Label('Kata Sandi'),
                  const SizedBox(height: 6),
                  _Field(
                    controller: _passCtrl,
                    hint: 'Ketik kata sandi Anda',
                    icon: Icons.lock_outline_rounded,
                    obscure: _obscure,
                    suffix: IconButton(
                      icon: Icon(
                          _obscure
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size: 18,
                          color: SC.textLight),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: _showForgotDialog,
                    child: const Text('Lupa kata sandi?',
                        style: TextStyle(
                            fontSize: 12,
                            color: SC.bgBlue1,
                            fontWeight: FontWeight.w600)),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: SC.red.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                        border:
                            Border.all(color: SC.red.withValues(alpha: 0.3)),
                      ),
                      child: Text(_error!,
                          style: const TextStyle(fontSize: 12, color: SC.red)),
                    ),
                  ],
                  const SizedBox(height: 20),
                  _MasukButton(loading: _loading, onTap: _doLogin),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildRoleFields() {
    switch (_role) {
      case 'Guru':
        return [
          const _Label('Nomor Induk Pegawai + Kelas Berapa'),
          const SizedBox(height: 4),
          Text('Contoh: NIP 1010 masuk kelas 1 → ketik 10101',
              style: TextStyle(
                  fontSize: 11,
                  color: SC.sidebarTop.withValues(alpha: 0.7),
                  fontStyle: FontStyle.italic)),
          const SizedBox(height: 6),
          _Field(
            controller: _nipKelasCtrl,
            hint: 'Ketik NIP + nomor kelas (contoh: 10101)',
            icon: Icons.badge_outlined,
            keyboardType: TextInputType.number,
            digitsOnly: true,
          ),
        ];
      case 'Orang Tua':
        return [
          const _Label('Nomor Induk Siswa'),
          const SizedBox(height: 6),
          _Field(
            controller: _nisCtrl,
            hint: 'Ketik NIS siswa (contoh: 20.21.I.1279)',
            icon: Icons.person_outline_rounded,
            keyboardType: TextInputType.text,
            digitsOnly: false,
          ),
        ];
      case 'Administrator':
        return [
          const _Label('Surel'),
          const SizedBox(height: 6),
          _Field(
            controller: _emailCtrl,
            hint: 'Ketik surel Anda',
            icon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
          ),
        ];
      default:
        return [];
    }
  }

  void _showForgotDialog() {
    showDialog(
        context: context,
        builder: (_) => AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              title: const Text('Lupa Kata Sandi',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              content: const Text(
                  'Hubungi administrator sekolah untuk mereset kata sandi.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Tutup'))
              ],
            ));
  }
}

class _FallbackLogo extends StatelessWidget {
  const _FallbackLogo();
  @override
  Widget build(BuildContext context) {
    return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.school_rounded,
          size: 56, color: SC.bgBlue1.withValues(alpha: 0.5)),
      const SizedBox(height: 6),
      const Text('SoRA',
          style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              fontStyle: FontStyle.italic,
              color: SC.bgBlue1)),
      const Text('Smart Output Responsive Aid',
          style: TextStyle(fontSize: 9, color: SC.textMid)),
    ]);
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);
  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(
          fontSize: 13, fontWeight: FontWeight.w600, color: SC.textDark));
}

class _RoleDropdown extends StatelessWidget {
  final String value;
  final void Function(String?) onChanged;
  const _RoleDropdown({required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: SC.sidebarBorder),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          icon: const Icon(Icons.keyboard_arrow_down_rounded,
              color: SC.textMid, size: 20),
          isExpanded: true,
          style: const TextStyle(
              fontSize: 14, color: SC.textDark, fontFamily: 'Georgia'),
          items: ['Guru', 'Orang Tua', 'Administrator']
              .map((r) => DropdownMenuItem(
                    value: r,
                    child: Row(children: [
                      const Icon(Icons.person_outline_rounded,
                          size: 18, color: SC.bgBlue1),
                      const SizedBox(width: 8),
                      Text(r),
                    ]),
                  ))
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscure;
  final TextInputType? keyboardType;
  final Widget? suffix;
  final bool digitsOnly;

  const _Field({
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.keyboardType,
    this.suffix,
    this.digitsOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: SC.sidebarBorder),
      ),
      child: Row(children: [
        const SizedBox(width: 12),
        Icon(icon, size: 18, color: SC.bgBlue1),
        Expanded(
          child: TextField(
            controller: controller,
            obscureText: obscure,
            keyboardType: keyboardType,
            inputFormatters:
                digitsOnly ? [FilteringTextInputFormatter.digitsOnly] : null,
            style: const TextStyle(fontSize: 13, color: SC.textDark),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(fontSize: 12, color: SC.textLight),
              border: InputBorder.none,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
              isDense: true,
            ),
          ),
        ),
        if (suffix != null) suffix!,
      ]),
    );
  }
}

class _MasukButton extends StatelessWidget {
  final bool loading;
  final VoidCallback onTap;
  const _MasukButton({required this.loading, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: loading ? null : onTap,
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: SC.btnBlue,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
                color: SC.btnBlue.withValues(alpha: 0.4),
                blurRadius: 12,
                offset: const Offset(0, 4))
          ],
        ),
        child: Center(
            child: loading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2.5))
                : const Text('Masuk',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 0.5))),
      ),
    );
  }
}
