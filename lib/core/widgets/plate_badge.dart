import 'package:flutter/material.dart';



import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

/// Plat nomor bergaya plat Indonesia: latar gelap, teks putih tabular,
/// sudut kecil. Identitas kendaraan, dipakai di baris, detail, dan peta.
class PlateBadge extends StatelessWidget {
  const PlateBadge(this.plateNumber, {super.key, this.compact = false});

  final String plateNumber;

  /// Lebih kecil untuk label di atas penanda peta.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(AppRadius.mark),
      ),
      child: Text(
        plateNumber.toUpperCase(),
        maxLines: 1,
        style: AppText.plate.copyWith(fontSize: compact ? 10.5 : 12),
      ),
    );
  }
}
