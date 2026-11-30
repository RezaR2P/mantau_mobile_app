import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (index) => shell.goBranch(
          index,
          initialLocation: index == shell.currentIndex,
        ),
        destinations: const [
          NavigationDestination(
              icon: Icon(LucideIcons.layoutDashboard), label: 'Beranda'),
          NavigationDestination(icon: Icon(LucideIcons.map), label: 'Peta'),
          NavigationDestination(
              icon: Icon(LucideIcons.car), label: 'Kendaraan'),
          NavigationDestination(
              icon: Icon(LucideIcons.bell), label: 'Notifikasi'),
          NavigationDestination(
              icon: Icon(LucideIcons.user), label: 'Profil'),
        ],
      ),
    );
  }
}
