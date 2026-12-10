import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/widgets/app_bottom_nav.dart';
import '../../notifications/presentation/notification_controller.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Lencana notifikasi diperbarui berkala selama aplikasi aktif.
    // Diganti stream realtime di Fase 2.
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      final lifecycle = WidgetsBinding.instance.lifecycleState;
      if (lifecycle == null || lifecycle == AppLifecycleState.resumed) {
        ref.invalidate(unreadCountProvider);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shell = widget.shell;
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
