import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/realtime/realtime_badge.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/group_panel.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/metric_text.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/status_dot.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/dashboard_repository.dart';
import '../domain/dashboard_stats.dart';

final dashboardStatsProvider = FutureProvider.autoDispose<DashboardStats>(
  (ref) => ref.watch(dashboardRepositoryProvider).fetchStats(),
  retry: (_, _) => null,
);

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    try {
      ref.invalidate(dashboardStatsProvider);
      await ref.read(dashboardStatsProvider.future);
    } catch (_) {
      // Pesan error sudah ditampilkan oleh layar
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
          const Text('Gagal memuat ringkasan',
              textAlign: TextAlign.center, style: AppText.body),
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
      appBar: AppBar(
        title: const Text('Beranda'),
        actions: const [RealtimeBadge()],
      ),
      body: RefreshIndicator(onRefresh: () => _refresh(ref), child: body),
    );
  }
}

String _decimal(double value) => value.toStringAsFixed(1).replaceAll('.', ',');

class _Content extends StatelessWidget {
  const _Content({
    required this.stats,
    required this.name,
    required this.isStale,
  });

  final DashboardStats stats;
  final String? name;
  final bool isStale;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.md, AppSpacing.xs, AppSpacing.md, AppSpacing.lg),
      children: [
        Text(
          name == null || name!.isEmpty ? 'Halo' : 'Halo, $name',
          style: AppText.body,
        ),
        if (isStale) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Pembaruan gagal, data mungkin sudah lama',
            style: AppText.caption.copyWith(color: AppColors.idle),
          ),
        ],
        const SectionHeader('Armada'),
        _FleetPanel(stats: stats),
        const SectionHeader('Hari ini'),
        GroupPanel(
          children: [
            KeyValueRow('Jarak tempuh', '${_decimal(stats.distanceTodayKm)} km'),
            KeyValueRow(
              'Perangkat online',
              '${stats.onlineDevices} dari ${stats.totalDevices}',
            ),
          ],
        ),
      ],
    );
  }
}

/// Total kendaraan, batang proporsi status, lalu rincian per status
class _FleetPanel extends StatelessWidget {
  const _FleetPanel({required this.stats});

  final DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    final segments = [
      (stats.activeVehicles, AppColors.moving),
      (stats.idleVehicles, AppColors.idle),
      (stats.offlineVehicles, AppColors.offline),
    ].where((segment) => segment.$1 > 0).toList();

    return GroupPanel(
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Total kendaraan', style: AppText.label),
              const SizedBox(height: AppSpacing.xs),
              MetricText('${stats.totalVehicles}', large: true),
              if (segments.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: SizedBox(
                    height: 6,
                    child: Row(
                      children: [
                        for (final (count, color) in segments)
                          Expanded(
                            flex: count,
                            child: ColoredBox(color: color),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        _StatusRow(
          color: AppColors.moving,
          label: 'Bergerak',
          count: stats.activeVehicles,
        ),
        _StatusRow(
          color: AppColors.idle,
          label: 'Diam',
          count: stats.idleVehicles,
        ),
        _StatusRow(
          color: AppColors.offline,
          label: 'Offline',
          count: stats.offlineVehicles,
        ),
      ],
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.color,
    required this.label,
    required this.count,
  });

  final Color color;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 13),
      child: Row(
        children: [
          StatusDot(color: color, label: label),
          const Spacer(),
          MetricText('$count'),
        ],
      ),
    );
  }
}
