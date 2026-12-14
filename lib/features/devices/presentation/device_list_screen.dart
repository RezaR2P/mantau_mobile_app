import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_list_row.dart';
import '../../../core/widgets/group_panel.dart';
import '../../../core/widgets/status_dot.dart';
import '../../dashboard/presentation/dashboard_screen.dart';
import '../../vehicles/domain/vehicle.dart';
import '../../vehicles/presentation/all_vehicles_provider.dart';
import '../../vehicles/presentation/vehicle_card.dart' show timeAgo;
import '../../vehicles/presentation/vehicle_list_controller.dart';
import '../data/device_repository.dart';
import '../domain/device.dart';

final deviceListProvider = FutureProvider.autoDispose<List<Device>>(
  (ref) => ref.watch(deviceRepositoryProvider).fetchAll(),
  retry: (_, _) => null,
);

class DeviceListScreen extends ConsumerWidget {
  const DeviceListScreen({super.key});

  Future<void> _move(BuildContext context, WidgetRef ref, Device device) async {
    final vehicleId = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (_) => _VehiclePicker(device: device),
    );
    if (vehicleId == null || !context.mounted) return;

    try {
      await ref.read(deviceRepositoryProvider).move(device.id, vehicleId);
      ref.invalidate(deviceListProvider);
      ref.invalidate(allVehiclesProvider);
      ref.invalidate(vehicleListProvider);
      ref.invalidate(dashboardStatsProvider);
    } on DeviceFailure catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _refresh(WidgetRef ref) async {
    try {
      ref.invalidate(deviceListProvider);
      await ref.read(deviceListProvider.future);
    } catch (_) {
      // Pesan error sudah ditampilkan oleh daftar
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(deviceListProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Perangkat')),
      floatingActionButton: FloatingActionButton.extended(
        elevation: 0,
        highlightElevation: 0,
        onPressed: () => context.push('/devices/new'),
        icon: const Icon(PhosphorIconsRegular.plus),
        label: const Text('Tambah'),
      ),
      body: RefreshIndicator(
        onRefresh: () => _refresh(ref),
        child: list.when(
          skipLoadingOnRefresh: true,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => _Message(
            text: 'Gagal memuat perangkat',
            action: OutlinedButton(
              onPressed: () => ref.invalidate(deviceListProvider),
              child: const Text('Coba lagi'),
            ),
          ),
          data: (items) {
            if (items.isEmpty) {
              return const _Message(
                text: 'Belum ada perangkat.\nKetuk Tambah, lalu masukkan nomor '
                    'seri dan kunci perangkat untuk memasangnya ke kendaraan.',
              );
            }
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              // Ruang bawah agar baris terakhir tidak tertutup tombol
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md, AppSpacing.xs, AppSpacing.md, 96),
              children: [
                GroupPanel(
                  dividerIndent: AppSpacing.md + 22 + 14,
                  children: [
                    for (final device in items)
                      _DeviceRow(
                        device: device,
                        onTap: () => _move(context, ref, device),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DeviceRow extends StatelessWidget {
  const _DeviceRow({required this.device, required this.onTap});

  final Device device;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final lastSeen = device.lastSeenAt;

    return AppListRow(
      icon: PhosphorIconsRegular.broadcast,
      title: device.serialNumber,
      subtitle: '${device.vehicleName} · ${device.vehiclePlate}',
      trailing: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusDot(
            color: device.isOnline ? AppColors.moving : AppColors.offline,
            label: device.isOnline ? 'Online' : 'Offline',
          ),
          const SizedBox(height: 3),
          Text(
            lastSeen == null ? 'Belum mengirim data' : timeAgo(lastSeen),
            style: AppText.caption,
          ),
        ],
      ),
      onTap: onTap,
    );
  }
}

/// Memilih kendaraan tujuan: hanya yang belum memiliki perangkat
class _VehiclePicker extends ConsumerWidget {
  const _VehiclePicker({required this.device});

  final Device device;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehicles = ref.watch(allVehiclesProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.md, 0, AppSpacing.md, AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pindahkan ${device.serialNumber} ke', style: AppText.heading),
            const SizedBox(height: AppSpacing.sm),
            vehicles.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, _) => const Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: Text('Gagal memuat kendaraan', style: AppText.body),
              ),
              data: (items) {
                final free =
                    items.where((Vehicle v) => v.deviceId == null).toList();
                if (free.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: Text(
                      'Semua kendaraan sudah memiliki perangkat. '
                      'Tambah kendaraan baru dari tab Kendaraan.',
                      style: AppText.body,
                    ),
                  );
                }
                return Flexible(
                  child: SingleChildScrollView(
                    child: GroupPanel(
                      children: [
                        for (final vehicle in free)
                          AppListRow(
                            title: vehicle.name,
                            subtitle: vehicle.plateNumber,
                            onTap: () => Navigator.pop(context, vehicle.id),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Pesan yang tetap bisa ditarik untuk memuat ulang
class _Message extends StatelessWidget {
  const _Message({required this.text, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.xl),
      children: [
        Text(text, textAlign: TextAlign.center, style: AppText.body),
        if (action != null) ...[const SizedBox(height: AppSpacing.md), action!],
      ],
    );
  }
}
