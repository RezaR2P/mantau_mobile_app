import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';



import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import 'group_panel.dart';

/// Keadaan kosong/gagal bersama: ikon polos, judul, penjelasan singkat,
/// dan tombol tindakan opsional. Tetap bisa ditarik untuk memuat ulang
/// bila ditaruh di dalam RefreshIndicator.
class AppStateView extends StatelessWidget {
  const AppStateView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.scrollable = true,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// false untuk keadaan di dalam panel/kotak tetap (bukan layar penuh).
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl, vertical: AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 36, color: AppColors.lineStrong),
          const SizedBox(height: AppSpacing.md),
          Text(title, textAlign: TextAlign.center, style: AppText.bodyStrong),
          if (message != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(message!, textAlign: TextAlign.center, style: AppText.body),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
    if (!scrollable) return Center(child: content);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [const SizedBox(height: AppSpacing.xl), content],
    );
  }
}

/// Keadaan gagal memuat, seragam di semua layar.
class AppErrorView extends StatelessWidget {
  const AppErrorView({
    super.key,
    required this.title,
    this.message = 'Periksa koneksi, lalu coba lagi.',
    this.onRetry,
  });

  final String title;
  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => AppStateView(
        icon: PhosphorIconsRegular.warningCircle,
        title: title,
        message: message,
        actionLabel: onRetry == null ? null : 'Coba lagi',
        onAction: onRetry,
      );
}

/// Kerangka panel saat memuat: baris-baris abu datar seukuran baris daftar,
/// menggantikan spinner tengah. Tanpa kilau/gradien, sesuai arah Instrumen.
class PanelSkeleton extends StatelessWidget {
  const PanelSkeleton({super.key, this.rows = 4, this.padding});

  final int rows;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: padding ??
          const EdgeInsets.fromLTRB(
              AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.lg),
      children: [
        GroupPanel(
          children: [
            for (var i = 0; i < rows; i++) const _SkeletonRow(),
          ],
        ),
      ],
    );
  }
}

class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: 14),
      child: Row(
        children: [
          const _Bar(width: 22, height: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                _Bar(width: 140, height: 13),
                SizedBox(height: 7),
                _Bar(width: 90, height: 11),
              ],
            ),
          ),
          const _Bar(width: 52, height: 13),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.width, required this.height});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.line,
          borderRadius: BorderRadius.circular(AppRadius.mark),
        ),
      );
}
