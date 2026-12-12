import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../data/geofence_repository.dart';
import '../domain/geofence.dart';

final geofenceListProvider = FutureProvider.autoDispose<List<Geofence>>(
  (ref) => ref.watch(geofenceRepositoryProvider).fetchAll(),
  retry: (_, _) => null,
);

class GeofenceListScreen extends ConsumerWidget {
  const GeofenceListScreen({super.key});

  Future<void> _toggle(
      BuildContext context, WidgetRef ref, Geofence geofence, bool value) async {
    try {
      await ref
          .read(geofenceRepositoryProvider)
          .update(geofence.copyWith(isActive: value));
      ref.invalidate(geofenceListProvider);
    } on GeofenceFailure catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _refresh(WidgetRef ref) async {
    try {
      ref.invalidate(geofenceListProvider);
      await ref.read(geofenceListProvider.future);
    } catch (_) {
      // Pesan error sudah ditampilkan oleh daftar
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(geofenceListProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Geofence')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/geofences/new'),
        icon: const Icon(LucideIcons.plus),
        label: const Text('Tambah'),
      ),
      body: RefreshIndicator(
        onRefresh: () => _refresh(ref),
        child: list.when(
          skipLoadingOnRefresh: true,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => _Message(
            text: 'Gagal memuat geofence',
            action: OutlinedButton(
              onPressed: () => ref.invalidate(geofenceListProvider),
              child: const Text('Coba lagi'),
            ),
          ),
          data: (items) {
            if (items.isEmpty) {
              return const _Message(
                text: 'Belum ada geofence.\nKetuk Tambah untuk membuat area '
                    'dan dapatkan notifikasi saat kendaraan masuk atau keluar.',
              );
            }
            return ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              // Ruang bawah agar item terakhir tidak tertutup tombol
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md, AppSpacing.md, AppSpacing.md, 96),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, index) => _GeofenceTile(
                geofence: items[index],
                onTap: () => context.push('/geofences/${items[index].id}'),
                onToggle: (value) => _toggle(context, ref, items[index], value),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _GeofenceTile extends StatelessWidget {
  const _GeofenceTile({
    required this.geofence,
    required this.onTap,
    required this.onToggle,
  });

  final Geofence geofence;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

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
              child: const Icon(LucideIcons.mapPin, color: AppColors.brand500),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(geofence.name,
                      style: text.titleLarge?.copyWith(fontSize: 16)),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '${geofence.isPolygon ? '${geofence.polygon.length} titik' : '${geofence.radiusMeters} m'}'
                    ' · ${geofence.type.label} · '
                    '${geofence.vehicleIds.length} kendaraan',
                    style: text.labelMedium,
                  ),
                ],
              ),
            ),
            Switch(value: geofence.isActive, onChanged: onToggle),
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
