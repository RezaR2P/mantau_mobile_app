import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';



import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_list_row.dart';
import '../../../core/widgets/group_panel.dart';
import '../../../core/widgets/state_views.dart';
import '../data/geofence_repository.dart';
import '../domain/geofence.dart';

final geofenceListProvider = FutureProvider.autoDispose<List<Geofence>>(
  (ref) => ref.watch(geofenceRepositoryProvider).fetchAll(),
  retry: (_, _) => null,
);

class GeofenceListScreen extends ConsumerStatefulWidget {
  const GeofenceListScreen({super.key});

  @override
  ConsumerState<GeofenceListScreen> createState() => _GeofenceListScreenState();
}

class _GeofenceListScreenState extends ConsumerState<GeofenceListScreen> {
  /// Nilai saklar yang baru diminta dan belum dikonfirmasi server.
  /// Saklar langsung berpindah; bila gagal, kembali ke nilai semula.
  final Map<String, bool> _pending = {};

  Future<void> _toggle(Geofence geofence, bool value) async {
    setState(() => _pending[geofence.id] = value);
    try {
      await ref
          .read(geofenceRepositoryProvider)
          .update(geofence.copyWith(isActive: value));
      ref.invalidate(geofenceListProvider);
      // Tunggu daftar baru supaya saklar tidak sempat berkedip ke nilai lama
      await ref.read(geofenceListProvider.future);
    } on GeofenceFailure catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      // Gagal memuat ulang daftar; pesan error ditampilkan oleh daftar
    } finally {
      if (mounted) setState(() => _pending.remove(geofence.id));
    }
  }

  Future<void> _refresh() async {
    try {
      ref.invalidate(geofenceListProvider);
      await ref.read(geofenceListProvider.future);
    } catch (_) {
      // Pesan error sudah ditampilkan oleh daftar
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(geofenceListProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Geofence')),
      floatingActionButton: FloatingActionButton.extended(
        elevation: 0,
        highlightElevation: 0,
        onPressed: () => context.push('/geofences/new'),
        icon: const Icon(PhosphorIconsRegular.plus),
        label: const Text('Tambah'),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: list.when(
          skipLoadingOnRefresh: true,
          loading: () => const PanelSkeleton(),
          error: (_, _) => AppErrorView(
            title: 'Gagal memuat geofence',
            onRetry: () => ref.invalidate(geofenceListProvider),
          ),
          data: (items) {
            if (items.isEmpty) {
              return AppStateView(
                icon: PhosphorIconsRegular.mapPin,
                title: 'Belum ada geofence',
                message: 'Buat area dan dapatkan notifikasi saat kendaraan '
                    'masuk atau keluar.',
                actionLabel: 'Tambah geofence',
                onAction: () => context.push('/geofences/new'),
              );
            }
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              // Ruang bawah agar baris terakhir tidak tertutup tombol
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md, AppSpacing.xs, AppSpacing.md, 96),
              children: [
                GroupPanel(
                  children: [
                    for (final geofence in items)
                      AppListRow(
                        icon: geofence.isPolygon
                            ? PhosphorIconsRegular.polygon
                            : PhosphorIconsRegular.mapPin,
                        title: geofence.name,
                        subtitle: '${geofence.isPolygon ? '${geofence.polygon.length} titik' : '${geofence.radiusMeters} m'}'
                            ' · ${geofence.type.label} · '
                            '${geofence.vehicleIds.length} kendaraan',
                        trailing: Switch(
                          value: _pending[geofence.id] ?? geofence.isActive,
                          onChanged: (value) => _toggle(geofence, value),
                        ),
                        onTap: () => context.push('/geofences/${geofence.id}'),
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

