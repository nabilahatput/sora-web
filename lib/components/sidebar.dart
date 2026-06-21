import 'package:flutter/material.dart';
import '../utils/colors.dart';
import '../services/auth_service.dart';
import '../screens/login_screen.dart';
import '../screens/edit_profil_screen.dart';

enum SoraPage { beranda, kelas, laporan, pindai, tentang }

class SoraSidebar extends StatefulWidget {
  final SoraPage activePage;
  final String? activeKelas;
  final String? activeMapel;
  final void Function(SoraPage) onNav;
  final void Function(String mapel)? onMapelSelect;
  final VoidCallback? onBack;

  const SoraSidebar({
    super.key,
    required this.activePage,
    required this.onNav,
    this.activeKelas,
    this.activeMapel,
    this.onMapelSelect,
    this.onBack,
  });

  @override
  State<SoraSidebar> createState() => _SoraSidebarState();
}

class _SoraSidebarState extends State<SoraSidebar> {
  bool kelasExpanded = false;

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
    kelasExpanded = widget.activePage == SoraPage.kelas;
  }

  @override
  void didUpdateWidget(covariant SoraSidebar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.activePage == SoraPage.kelas && !kelasExpanded) {
      kelasExpanded = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isGuru = AuthService.instance.currentUser?.role == 'Guru';

    return Container(
      width: 230,
      decoration: const BoxDecoration(gradient: SC.sidebarGradient),
      child: Column(children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Logo ────────────────────────────────────────────────
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                  padding:
                      const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2), width: 1.5),
                  ),
                  child: SizedBox(
                    height: 75,
                    child: Image.asset(
                      'assets/images/logo_sora.jpg',
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const _FallbackLogo(),
                    ),
                  ),
                ),

                if (widget.activeKelas != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(widget.activeKelas!,
                        style: TextStyle(
                            fontSize: 11,
                            color: Colors.white.withValues(alpha: 0.7),
                            fontWeight: FontWeight.w600)),
                  ),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Divider(
                      color: Colors.white.withValues(alpha: 0.15), height: 16),
                ),

                // ── User card – klik untuk edit profil (khusus guru) ─────
                // ✅ FIX: ListenableBuilder dengerin AuthService.instance
                // langsung. Kapanpun foto/nama berubah, card ini otomatis
                // rebuild sendiri tanpa bergantung pada hasil showDialog().
                ListenableBuilder(
                  listenable: AuthService.instance,
                  builder: (context, _) {
                    final liveUser = AuthService.instance.currentUser;
                    if (liveUser == null) return const SizedBox.shrink();
                    return GestureDetector(
                      onTap: isGuru
                          ? () {
                              showDialog<bool>(
                                context: context,
                                builder: (_) => const EditProfilDialog(),
                              );
                            }
                          : null,
                      child: _UserCard(user: liveUser, isGuru: isGuru),
                    );
                  },
                ),
                const SizedBox(height: 4),

                _SideItem(
                  icon: Icons.home_rounded,
                  label: 'Beranda',
                  isActive: widget.activePage == SoraPage.beranda,
                  onTap: () => widget.onNav(SoraPage.beranda),
                ),

                _SideItem(
                  icon: Icons.crop_square_outlined,
                  label: 'Kelas',
                  isActive: widget.activePage == SoraPage.kelas,
                  hasArrow: true,
                  isExpanded: kelasExpanded,
                  onTap: () {
                    setState(() {
                      kelasExpanded = !kelasExpanded;
                    });
                    widget.onNav(SoraPage.kelas);
                  },
                ),

                if (kelasExpanded)
                  ..._mapelList.map((m) => _SubItem(
                        label: m,
                        icon: Icons.description_outlined,
                        isActive: widget.activeMapel == m,
                        onTap: () => widget.onMapelSelect?.call(m),
                      )),

                _SideItem(
                  icon: Icons.bar_chart_rounded,
                  label: 'Laporan Siswa',
                  isActive: widget.activePage == SoraPage.laporan,
                  onTap: () => widget.onNav(SoraPage.laporan),
                ),
                _SideItem(
                  icon: Icons.qr_code_scanner_rounded,
                  label: 'Pindai Kode QR',
                  isActive: widget.activePage == SoraPage.pindai,
                  onTap: () => widget.onNav(SoraPage.pindai),
                ),
                _SideItem(
                  icon: Icons.info_outline_rounded,
                  label: 'Tentang',
                  isActive: widget.activePage == SoraPage.tentang,
                  hasDot: widget.activePage == SoraPage.tentang,
                  onTap: () => widget.onNav(SoraPage.tentang),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Divider(
                      color: Colors.white.withValues(alpha: 0.15), height: 20),
                ),

                if (widget.onBack != null)
                  _SideItem(
                    icon: Icons.chevron_left_rounded,
                    label: 'Kembali',
                    onTap: widget.onBack!,
                  ),

                const SizedBox(height: 12),
              ],
            ),
          ),
        ),

        // ── Logout ──────────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
          child: GestureDetector(
            onTap: () => _confirmLogout(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
              ),
              child: Row(children: [
                Icon(Icons.logout_rounded,
                    size: 18, color: Colors.red.shade300),
                const SizedBox(width: 10),
                Text('Keluar',
                    style: TextStyle(
                        color: Colors.red.shade300,
                        fontSize: 13,
                        fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text('v1.0.0',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 11, color: Colors.white.withValues(alpha: 0.3))),
        ),
      ]),
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title:
            const Text('Keluar', style: TextStyle(fontWeight: FontWeight.w800)),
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
                backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }
}

// ── User Card ────────────────────────────────────────────────────────────

class _UserCard extends StatelessWidget {
  final AuthUser user;
  final bool isGuru;
  const _UserCard({required this.user, required this.isGuru});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      margin: const EdgeInsets.symmetric(horizontal: 14),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: isGuru ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: Colors.white.withValues(alpha: isGuru ? 0.35 : 0.2)),
      ),
      child: Row(children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.25),
            border: Border.all(
                color: Colors.white.withValues(alpha: 0.5), width: 1.5),
          ),
          child: ClipOval(
            child: user.fotoPath != null && user.fotoPath!.isNotEmpty
                ? Image.network(
                    user.fotoPath!,
                    fit: BoxFit.cover,
                    width: 38,
                    height: 38,
                    errorBuilder: (_, __, ___) {
                      return Center(
                        child: Text(
                          user.initials,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      );
                    },
                  )
                : Center(
                    child: Text(
                      user.initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(user.namaDisplay,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
            Text(user.role,
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6), fontSize: 10)),
          ]),
        ),
        if (isGuru)
          Icon(Icons.edit_outlined,
              size: 14, color: Colors.white.withValues(alpha: 0.7)),
      ]),
    );
  }
}

// ── Fallback Logo ───────────────────────────────────────────────────────

class _FallbackLogo extends StatelessWidget {
  const _FallbackLogo();
  @override
  Widget build(BuildContext context) {
    return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.2),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.school_rounded, color: Colors.white, size: 22),
      ),
      const SizedBox(height: 8),
      Text('SORA',
          style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontWeight: FontWeight.w800,
              fontSize: 13)),
    ]);
  }
}

// ── Sidebar Item ─────────────────────────────────────────────────────────

class _SideItem extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool isActive, hasArrow, hasDot, isExpanded;
  final VoidCallback onTap;
  const _SideItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isActive = false,
    this.hasArrow = false,
    this.hasDot = false,
    this.isExpanded = false,
  });
  @override
  State<_SideItem> createState() => _SideItemState();
}

class _SideItemState extends State<_SideItem> {
  bool _hovered = false;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: widget.isActive
                  ? Colors.white.withValues(alpha: 0.20)
                  : _hovered
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: widget.isActive
                  ? Border.all(color: Colors.white.withValues(alpha: 0.3))
                  : null,
            ),
            child: Row(children: [
              Icon(widget.icon,
                  size: 19,
                  color: widget.isActive
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.65)),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(widget.label,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: widget.isActive
                              ? FontWeight.w700
                              : FontWeight.w400,
                          color: widget.isActive
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.8)))),
              if (widget.hasDot)
                Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                        color: Colors.white, shape: BoxShape.circle)),
              if (widget.hasArrow)
                AnimatedRotation(
                  turns: widget.isExpanded ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(Icons.keyboard_arrow_down_rounded,
                      size: 16, color: Colors.white.withValues(alpha: 0.6)),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _SubItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;
  const _SubItem(
      {required this.label,
      required this.onTap,
      this.icon = Icons.description_outlined,
      this.isActive = false});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(left: 36, right: 14, top: 1, bottom: 1),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: isActive
              ? Colors.white.withValues(alpha: 0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(children: [
          Icon(icon, size: 13, color: Colors.white.withValues(alpha: 0.6)),
          const SizedBox(width: 7),
          Text(label,
              style: TextStyle(
                  fontSize: 12,
                  color: isActive
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.75),
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w400)),
        ]),
      ),
    );
  }
}
