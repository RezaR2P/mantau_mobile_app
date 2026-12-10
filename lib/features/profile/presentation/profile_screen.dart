import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/foundation.dart';

import '../../../core/theme/app_spacing.dart';
import '../../auth/presentation/auth_controller.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).value;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              user?.name ?? '',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(user?.email ?? ''),
            const SizedBox(height: AppSpacing.lg),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(LucideIcons.mapPin),
              title: const Text('Geofence'),
              subtitle: const Text('Area dan notifikasi masuk atau keluar'),
              trailing: const Icon(LucideIcons.chevronRight),
              onTap: () => context.push('/geofences'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(LucideIcons.radio),
              title: const Text('Perangkat'),
              subtitle: const Text('Pasang atau pindahkan perangkat pelacak'),
              trailing: const Icon(LucideIcons.chevronRight),
              onTap: () => context.push('/devices'),
            ),
            if (kDebugMode)
              TextButton(
                onPressed: () => context.push('/design'),
                child: const Text('Galeri desain'),
              ),
            const Spacer(),
            OutlinedButton(
              onPressed: () =>
                  ref.read(authControllerProvider.notifier).logout(),
              child: const Text('Keluar'),
            ),
          ],
        ),
      ),
    );
  }
}
