import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/dashboard_repository.dart';
import '../domain/dashboard_stats.dart';

final dashboardStatsProvider = FutureProvider.autoDispose<DashboardStats>(
  (ref) => ref.watch(dashboardRepositoryProvider).fetchStats(),
  retry: (_, _) => null,
);

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => _poll());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Memuat ulang hanya saat tab Beranda terlihat dan aplikasi aktif
  void _poll() {
    final path = GoRouter.of(context)
        .routerDelegate
        .currentConfiguration
        .last
        .matchedLocation;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (path != '/home' ||
        (lifecycle != null && lifecycle != AppLifecycleState.resumed)) {
      return;
    }
    if (!ref.read(dashboardStatsProvider).isLoading) {
      ref.invalidate(dashboardStatsProvider);
    }
  }

  Future<void> _refresh() async {
    try {
      ref.invalidate(dashboardStatsProvider);
      await ref.read(dashboardStatsProvider.future);
    } catch (_) {
      // Pesan error sudah ditampilkan oleh layar
    }
  }

  @override
  Widget build(BuildContext context) {
    final stats = ref.watch(dashboardStatsProvider);
    final data = stats.value;
    final name = ref.watch(authControllerProvider).value?.name;

    final Widget body;
    if (data != null) {
      body = _Content(stats: data, name: name, isStale: stats.hasError);
    } else if (stats.hasError) {
      body = ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.xl),
        children: [
          const Text('Gagal memuat ringkasan', textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton(
            onPressed: () => ref.invalidate(dashboardStatsProvider),
            child: const Text('Coba lagi'),
          ),
        ],
      );
    } else {
      body = const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Beranda')),
      body: RefreshIndicator(onRefresh: _refresh, child: body),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.stats, required this.name, required this.isStale});

  final DashboardStats stats;
  final String? name;
  final bool isStale;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Text(name == null || name!.isEmpty ? 'Halo' : 'Halo, $name',
            style: text.titleLarge),
        if (isStale) ...[
          const SizedBox(height: AppSpacing.sm),
          const Text('Pembaruan gagal, data mungkin sudah lama'),
        ],
        const SizedBox(height: AppSpacing.md),
        _TotalCard(total: stats.totalVehicles),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: _StatTile(
                label: 'Bergerak',
                value: '${stats.activeVehicles}',
                color: AppColors.statusMoving,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _StatTile(
                label: 'Diam',
                value: '${stats.idleVehicles}',
                color: AppColors.statusIdle,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _StatTile(
                label: 'Offline',
                value: '${stats.offlineVehicles}',
                color: AppColors.statusOffline,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _InfoRow(
          icon: LucideIcons.route,
          label: 'Jarak hari ini',
          value: '${stats.distanceTodayKm.toStringAsFixed(1)} km',
        ),
        const SizedBox(height: AppSpacing.sm),
        _InfoRow(
          icon: LucideIcons.radio,
          label: 'Perangkat online',
          value: '${stats.onlineDevices} dari ${stats.totalDevices}',
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => context.go('/map'),
                icon: const Icon(LucideIcons.map),
                label: const Text('Buka peta'),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => context.go('/vehicles'),
                icon: const Icon(LucideIcons.car),
                label: const Text('Kendaraan'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TotalCard extends StatelessWidget {
  const _TotalCard({required this.total});

  final int total;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.brand600,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.car, color: AppColors.surface, size: 32),
          const SizedBox(width: AppSpacing.md),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$total',
                  style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: AppColors.surface)),
              const Text('Total kendaraan',
                  style: TextStyle(color: AppColors.surface)),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile(
      {required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.md, horizontal: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.borderSoft),
      ),
      child: Column(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(value, style: text.titleLarge),
          Text(label, style: text.labelMedium),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.borderSoft),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.brand500),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(label, style: text.bodyMedium)),
          Text(value, style: text.titleLarge?.copyWith(fontSize: 16)),
        ],
      ),
    );
  }
}
