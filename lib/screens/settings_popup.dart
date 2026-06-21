// lib/screens/settings_popup.dart
// Matches screenshot: white dialog, gear icon title, grey content box, "Tutup" blue button.
import 'package:flutter/material.dart';
import '../utils/colors.dart';

class SettingsPopup extends StatelessWidget {
  const SettingsPopup({super.key});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 8,
      child: Container(
        width: 420,
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Title row
            Row(children: [
              const Icon(Icons.settings_rounded, size: 24, color: SC.textDark),
              const SizedBox(width: 10),
              const Text('Settings',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: SC.textDark)),
              const Spacer(),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Icon(Icons.close_rounded,
                    color: SC.textMid, size: 20),
              ),
            ]),
            const SizedBox(height: 20),

            // Content box
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F2F8),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Pengaturan sistem SORA.\n\n'
                'Aplikasi: SORA v1.0.0\n'
                'Sekolah: SLBN CICENDO\n'
                'Platform: Android Tablet\n',
                style:
                    TextStyle(fontSize: 14, color: SC.textDark, height: 1.65),
              ),
            ),
            const SizedBox(height: 20),

            // Tutup button
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A237E),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              child: const Text('Tutup',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}
