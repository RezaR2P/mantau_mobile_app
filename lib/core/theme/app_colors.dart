import 'package:flutter/material.dart';

/// Token warna sesuai docs/design-system.md (arah "Instrumen").
/// Jangan menulis nilai warna langsung di widget.
abstract final class AppColors {
  // Netral
  static const paper = Color(0xFFF4F6F9);
  static const panel = Color(0xFFFFFFFF);
  static const line = Color(0xFFE1E6ED);
  static const lineStrong = Color(0xFFC5CDD9);
  static const ink = Color(0xFF0C1B31);
  static const ink2 = Color(0xFF34435A);
  static const ink3 = Color(0xFF66758A);

  // Aksen (biru dari logo), satu-satunya warna merek di antarmuka
  static const accent = Color(0xFF1E66CC);
  static const accentPressed = Color(0xFF1853A8);
  static const accentSoft = Color(0xFFE3EEFB);
  static const onAccent = Color(0xFFFFFFFF);

  // Status (hanya untuk makna status)
  static const moving = Color(0xFF1E8E5A);
  static const idle = Color(0xFFB7791F);
  static const offline = Color(0xFF8793A3);
  static const alert = Color(0xFFC8372D);

  /// Warna status dari nilai API: active, idle, offline, alert.
  static Color forStatus(String status) => switch (status) {
        'active' => moving,
        'idle' => idle,
        'alert' => alert,
        _ => offline,
      };

  // ---- Alias lama: supaya layar yang belum di-restyle tetap terkompilasi.
  // Hapus setelah semua layar memakai token baru (Fase 5).
  static const brand700 = accentPressed;
  static const brand600 = accentPressed;
  static const brand500 = accent;
  static const brand400 = accent;
  static const brand50 = accentSoft;
  static const canvas = paper;
  static const surface = panel;
  static const textHeading = ink;
  static const textBody = ink2;
  static const textMuted = ink3;
  static const borderSoft = line;
  static const borderStrong = lineStrong;
  static const statusMoving = moving;
  static const statusIdle = idle;
  static const statusOffline = offline;
  static const statusAlert = alert;
}
