import 'package:flutter/material.dart';



import 'app_colors.dart';

/// Gaya teks sesuai docs/design-system.md. Satu keluarga huruf; angka data
/// memakai angka tabular supaya sejajar.
abstract final class AppText {
  static const family = 'PlusJakartaSans';
  static const _tabular = [FontFeature.tabularFigures()];

  static const title = TextStyle(
    fontFamily: family,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.2,
    color: AppColors.ink,
  );
  static const heading = TextStyle(
    fontFamily: family,
    fontSize: 17,
    fontWeight: FontWeight.w700,
    height: 1.3,
    color: AppColors.ink,
  );
  static const body = TextStyle(
    fontFamily: family,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.4,
    color: AppColors.ink2,
  );
  static const bodyStrong = TextStyle(
    fontFamily: family,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: AppColors.ink,
  );
  static const caption = TextStyle(
    fontFamily: family,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.35,
    color: AppColors.ink3,
  );
  static const label = TextStyle(
    fontFamily: family,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.3,
    color: AppColors.ink3,
  );
  static const metric = TextStyle(
    fontFamily: family,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: AppColors.ink,
    fontFeatures: _tabular,
  );
  /// Label bagian/metrik gaya panel instrumen: huruf besar, renggang.
  /// Pemakai wajib meng-uppercase teksnya.
  static const sectionLabel = TextStyle(
    fontFamily: family,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    height: 1.3,
    letterSpacing: 0.8,
    color: AppColors.ink3,
  );

  /// Teks plat nomor di atas latar gelap.
  static const plate = TextStyle(
    fontFamily: family,
    fontSize: 12,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: 0.6,
    color: AppColors.onAccent,
    fontFeatures: _tabular,
  );

  static const metricLarge = TextStyle(
    fontFamily: family,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.1,
    color: AppColors.ink,
    fontFeatures: _tabular,
  );
}
