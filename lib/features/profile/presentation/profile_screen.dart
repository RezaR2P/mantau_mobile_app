import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_list_row.dart';
import '../../../core/widgets/group_panel.dart';
import '../../../core/widgets/section_header.dart';
import '../../auth/presentation/auth_controller.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).value;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.md, AppSpacing.xs, AppSpacing.md, AppSpacing.lg),
        children: [
          GroupPanel(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user?.name ?? '', style: AppText.heading),
                    const SizedBox(height: 2),
                    Text(user?.email ?? '', style: AppText.body),
                  ],
                ),
              ),
            ],
          ),
          const SectionHeader('Pengelolaan'),
          GroupPanel(
            dividerIndent: AppSpacing.md + 22 + 14,
            children: [
              AppListRow(
                icon: PhosphorIconsRegular.mapPin,
                title: 'Geofence',
                subtitle: 'Area dan notifikasi masuk atau keluar',
                showChevron: true,
                onTap: () => context.push('/geofences'),
              ),
              AppListRow(
                icon: PhosphorIconsRegular.broadcast,
                title: 'Perangkat',
                subtitle: 'Pasang atau pindahkan perangkat pelacak',
                showChevron: true,
                onTap: () => context.push('/devices'),
              ),
              // Galeri komponen hanya untuk pengembangan
              if (kDebugMode)
                AppListRow(
                  icon: PhosphorIconsRegular.paintBrush,
                  title: 'Galeri desain',
                  subtitle: 'Hanya tampil di mode debug',
                  showChevron: true,
                  onTap: () => context.push('/design'),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.alert),
            onPressed: () => ref.read(authControllerProvider.notifier).logout(),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }
}
