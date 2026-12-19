import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';



import '../../../core/realtime/realtime_badge.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_list_row.dart';
import '../../../core/widgets/group_panel.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/metric_text.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_dot.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../notifications/data/notification_repository.dart';
import '../../notifications/domain/app_notification.dart';
import '../../vehicles/domain/vehicle.dart';
import '../../vehicles/presentation/all_vehicles_provider.dart';
import '../../vehicles/presentation/vehicle_card.dart';
import '../data/dashboard_repository.dart';
import '../domain/dashboard_stats.dart';

final dashboardStatsProvider = FutureProvider.autoDispose<DashboardStats>(
  (ref) => ref.watch(dashboardRepositoryProvider).fetchStats(),
  retry: (_, _) => null,
);

/// Kejadian terakhir untuk beranda, dari endpoint notifikasi yang sama.
final recentEventsProvider =
    FutureProvider.autoDispose<List<AppNotification>>(
  (ref) async =>
      (await ref.watch(notificationRepositoryProvider).fetch(limit: 3)).items,
  retry: (_, _) => null,
);

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    try {
      ref.invalidate(dashboardStatsProvider);
      ref.invalidate(allVehiclesProvider);
      ref.invalidate(recentEventsProvider);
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
      body = AppErrorView(
        title: 'Gagal memuat ringkasan',
        onRetry: () => ref.invalidate(dashboardStatsProvider),
      );
    } else {
      body = const PanelSkeleton(rows: 5);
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

class _Content extends ConsumerWidget {
  const _Content({
    required this.stats,
    required this.name,
    required this.isStale,
  });

  final DashboardStats stats;
  final String? name;
  final bool isStale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.md, AppSpacing.xs, AppSpacing.md, AppSpacing.lg),
      children: [
        if (name != null && name!.isNotEmpty)
          Text(name!.toUpperCase(), style: AppText.sectionLabel),
        if (isStale) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Pembaruan gagal, data mungkin sudah lama',
            style: AppText.caption.copyWith(color: AppColors.idle),
          ),
        ],
        const _AttentionSection(),
        const SectionHeader('Armada'),
        _FleetPanel(stats: stats),
        const _RecentEventsSection(),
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
              Text('TOTAL KENDARAAN', style: AppText.sectionLabel),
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

/// Kendaraan yang butuh perhatian: peringatan, offline lama, atau belum
/// ada perangkat/data lokasi. Dari daftar kendaraan yang sudah ada;
/// bila gagal dimuat, bagian ini diam saja (ringkasan tetap tampil).
class _AttentionSection extends ConsumerWidget {
  const _AttentionSection();

  static bool _needsAttention(Vehicle vehicle, DateTime now) {
    if (vehicle.status == VehicleStatus.alert) return true;
    if (vehicle.deviceId == null || vehicle.location == null) return true;
    return vehicle.status == VehicleStatus.offline &&
        now.difference(vehicle.location!.updatedAt) >
            const Duration(hours: 1);
  }

  static int _priority(Vehicle vehicle) => switch (vehicle.status) {
        VehicleStatus.alert => 0,
        VehicleStatus.offline => 1,
        _ => 2,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehicles = ref.watch(allVehiclesProvider).value;
    if (vehicles == null) return const SizedBox.shrink();

    final now = DateTime.now();
    final attention = vehicles.where((v) => _needsAttention(v, now)).toList()
      ..sort((a, b) => _priority(a).compareTo(_priority(b)));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('Perlu perhatian'),
        if (attention.isEmpty)
          const GroupPanel(
            children: [
              AppListRow(
                icon: PhosphorIconsRegular.checks,
                title: 'Semua kendaraan terpantau',
                subtitle: 'Tidak ada peringatan atau offline lama',
              ),
            ],
          )
        else
          GroupPanel(
            dividerIndent: 52,
            children: [
              for (final vehicle in attention.take(5))
                VehicleRow(
                  vehicle: vehicle,
                  onTap: () => context.push('/vehicle/${vehicle.id}'),
                ),
            ],
          ),
      ],
    );
  }
}

/// Tiga kejadian terakhir (geofence, perangkat offline) dari notifikasi.
class _RecentEventsSection extends ConsumerWidget {
  const _RecentEventsSection();

  static IconData _icon(NotificationType type) => switch (type) {
        NotificationType.geofenceEnter => PhosphorIconsRegular.signIn,
        NotificationType.geofenceExit => PhosphorIconsRegular.signOut,
        NotificationType.deviceOffline => PhosphorIconsRegular.wifiSlash,
        NotificationType.other => PhosphorIconsRegular.bell,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = ref.watch(recentEventsProvider).value;
    if (events == null || events.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          'Kejadian terakhir',
          action: 'Semua',
          onAction: () => context.go('/alerts'),
        ),
        GroupPanel(
          children: [
            for (final event in events)
              AppListRow(
                icon: _icon(event.type),
                title: event.title,
                subtitle: event.message,
                trailing: Text(timeAgo(event.createdAt),
                    style: AppText.caption),
                showChevron: event.vehicleId != null,
                onTap: event.vehicleId == null
                    ? null
                    : () => context.push('/vehicle/${event.vehicleId}'),
              ),
          ],
        ),
      ],
    );
  }
}
