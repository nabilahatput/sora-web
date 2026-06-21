// lib/utils/colors.dart
import 'package:flutter/material.dart';

class SC {
  // ── Warna asli (tidak diubah) ─────────────────────────────────────────────
  static const sidebarTop = Color(0xFF3B82F6);
  static const sidebarBottom = Color(0xFF1E3A8A);
  static const activeMenu = Color(0xFF60A5FA);
  static const bgTop = Color(0xFFF4F6FB);
  static const bgBottom = Color(0xFFEDEFF5);
  static const tegurRed = Color(0xFFE74C3C);
  static const presensiGreen = Color(0xFF6AB04C);
  static const panggilBlue = Color(0xFF2D3E8B);
  static const textDark = Color(0xFF1E2A4A);
  static const textSub = Color(0xFF6B7280);
  static const cardWhite = Colors.white;

  // ── Alias (agar kode lain tidak perlu diubah) ─────────────────────────────
  static const textLight = Color(0xFF9CA3AF);
  static const textMid = textSub;
  static const sidebarBorder = Color(0xFFDDE1EE);
  static const sidebarBg = bgTop;
  static const bgBlue1 = sidebarTop;
  static const bgBlue2 = sidebarBottom;
  static const tableHeader = sidebarTop;
  static const green = presensiGreen;
  static const red = tegurRed;
  static const orange = Color(0xFFFF6F00);
  static const blue = panggilBlue;
  static const btnBlue = sidebarTop;

  // ── Chart colours ─────────────────────────────────────────────────────────
  static const pie1 = Color(0xFF7B1FA2);
  static const pie2 = Color(0xFFE91E63);
  static const barBlue = activeMenu;
  static const barBlue2 = sidebarBottom;

  // ── Gradients ─────────────────────────────────────────────────────────────

  /// Sidebar: biru gelap atas → bawah
  static const LinearGradient sidebarGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [sidebarTop, sidebarBottom],
  );

  /// Konten utama: abu terang
  static const LinearGradient mainBg = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [bgTop, bgBottom],
  );

  /// Table header gradient
  static const LinearGradient tableHeaderGrad = LinearGradient(
    colors: [sidebarTop, sidebarBottom],
  );

  // ── Shadow ────────────────────────────────────────────────────────────────
  static List<BoxShadow> shadow({double opacity = 0.08}) => [
        BoxShadow(
          color: Colors.black.withValues(alpha: opacity),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ];
}
