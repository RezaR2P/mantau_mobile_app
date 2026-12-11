import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/realtime/realtime_controller.dart';
import '../../../core/widgets/app_bottom_nav.dart';
import '../../notifications/presentation/notification_controller.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Koneksi realtime hidup selama shell ini ada (pengguna sudah login)
    // dan hanya saat aplikasi di layar depan.
    ref.watch(realtimeProvider);
    final unread = ref.watch(unreadCountProvider).value ?? 0;

    return Scaffold(
      body: shell,
      bottomNavigationBar: AppBottomNav(
        currentIndex: shell.currentIndex,
        onTap: (index) => shell.goBranch(
          index,
          initialLocation: index == shell.currentIndex,
        ),
        items: [
          const AppNavItem(
            label: 'Beranda',
            icon: PhosphorIconsRegular.house,
            activeIcon: PhosphorIconsFill.house,
          ),
          const AppNavItem(
            label: 'Peta',
            icon: PhosphorIconsRegular.mapTrifold,
            activeIcon: PhosphorIconsFill.mapTrifold,
          ),
          const AppNavItem(
            label: 'Kendaraan',
            icon: PhosphorIconsRegular.car,
            activeIcon: PhosphorIconsFill.car,
          ),
          AppNavItem(
            label: 'Notifikasi',
            icon: PhosphorIconsRegular.bell,
            activeIcon: PhosphorIconsFill.bell,
            badge: unread,
          ),
          const AppNavItem(
            label: 'Profil',
            icon: PhosphorIconsRegular.user,
            activeIcon: PhosphorIconsFill.user,
          ),
        ],
      ),
    );
  }
}
