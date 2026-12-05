import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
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
        onPressed: () => context.push('/devices/new'),
        icon: const Icon(LucideIcons.plus),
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
            return ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              // Ruang bawah agar item terakhir tidak tertutup tombol
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md, AppSpacing.md, AppSpacing.md, 96),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, index) => _DeviceTile(
                device: items[index],
                onTap: () => _move(context, ref, items[index]),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DeviceTile extends StatelessWidget {
  const _DeviceTile({required this.device, required this.onTap});

  final Device device;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final color =
        device.isOnline ? AppColors.statusMoving : AppColors.statusOffline;
    final lastSeen = device.lastSeenAt;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.borderSoft),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.brand50,
                borderRadius: BorderRadius.circular(AppRadius.control),
              ),
              child: const Icon(LucideIcons.radio, color: AppColors.brand500),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(device.serialNumber,
                      style: text.titleLarge?.copyWith(fontSize: 16)),
                  const SizedBox(height: AppSpacing.xs),
                  Text('${device.vehicleName} · ${device.vehiclePlate}',
                      style: text.bodyMedium),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    lastSeen == null
                        ? 'Belum pernah mengirim data'
                        : 'Terakhir terlihat ${timeAgo(lastSeen)}',
                    style: text.labelMedium,
                  ),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(device.isOnline ? 'Online' : 'Offline',
                    style: text.labelMedium?.copyWith(color: color)),
              ],
            ),
          ],
        ),
      ),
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
            Text('Pindahkan ${device.serialNumber} ke',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            vehicles.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, _) => const Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: Text('Gagal memuat kendaraan'),
              ),
              data: (items) {
                final free = items.where((Vehicle v) => v.deviceId == null);
                if (free.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: Text(
                      'Semua kendaraan sudah memiliki perangkat. '
                      'Tambah kendaraan baru dari tab Kendaraan.',
                    ),
                  );
                }
                return Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final vehicle in free)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(vehicle.name),
                          subtitle: Text(vehicle.plateNumber),
                          onTap: () => Navigator.pop(context, vehicle.id),
                        ),
                    ],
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
        Text(text, textAlign: TextAlign.center),
        if (action != null) ...[const SizedBox(height: AppSpacing.md), action!],
      ],
    );
  }
}
