import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';



import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/map_attribution.dart';
import '../../../core/widgets/map_tiles.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_list_row.dart';
import '../../../core/widgets/group_panel.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/metric_text.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/state_views.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../geofence/domain/geofence.dart';
import '../../geofence/presentation/geofence_layers.dart';
import '../../geofence/presentation/geofence_list_screen.dart';
import '../../map/presentation/vehicle_marker.dart';
import '../data/vehicle_repository.dart';
import '../domain/vehicle.dart';
import 'heading_label.dart';
import 'vehicle_card.dart';

final vehicleDetailProvider =
    FutureProvider.autoDispose.family<Vehicle, String>(
  (ref, id) => ref.watch(vehicleRepositoryProvider).fetchById(id),
  retry: (_, _) => null,
);

class VehicleDetailScreen extends ConsumerWidget {
  const VehicleDetailScreen({super.key, required this.vehicleId});

  final String vehicleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = vehicleDetailProvider(vehicleId);
    final detail = ref.watch(provider);
    final vehicle = detail.value;
    final error = detail.error;
    // Zona yang gagal dimuat tidak mengganggu halaman; peta tampil tanpa zona
    final zones = [
      for (final zone in ref.watch(geofenceListProvider).value ?? const <Geofence>[])
        if (zone.vehicleIds.contains(vehicleId)) zone,
    ];
    final isNotFound =
        error is DioException && error.response?.statusCode == 404;

    final Widget body;
    if (vehicle != null && !isNotFound) {
      body = _Content(
        vehicle: vehicle,
        isStale: detail.hasError,
        zones: zones,
      );
    } else if (detail.hasError) {
      body = isNotFound
          ? const AppStateView(
              icon: PhosphorIconsRegular.carSimple,
              title: 'Kendaraan tidak ditemukan',
              message: 'Kendaraan ini mungkin sudah dihapus.',
            )
          : AppErrorView(
              title: 'Gagal memuat detail kendaraan',
              onRetry: () => ref.invalidate(provider),
            );
    } else {
      body = const PanelSkeleton(rows: 5);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Kendaraan')),
      body: SafeArea(child: body),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({
    required this.vehicle,
    required this.isStale,
    required this.zones,
  });

  final Vehicle vehicle;
  final bool isStale;

  /// Zona geofence yang berlaku untuk kendaraan ini
  final List<Geofence> zones;

  @override
  Widget build(BuildContext context) {
    final location = vehicle.location;
    // Kecepatan dan arah lama tidak ditampilkan untuk kendaraan offline
    final isOnline = vehicle.status != VehicleStatus.offline;
    final speed = isOnline ? location?.speedKmh : null;
    final heading = isOnline ? location?.heading : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.md, AppSpacing.xs, AppSpacing.md, AppSpacing.lg),
      children: [
        if (isStale) ...[
          Text(
            'Pembaruan gagal, data mungkin sudah lama',
            textAlign: TextAlign.center,
            style: AppText.caption.copyWith(color: AppColors.idle),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        Container(
          height: 240,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.panel,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.line),
          ),
          child: location == null
              ? const AppStateView(
                  icon: PhosphorIconsRegular.mapPin,
                  title: 'Belum ada data lokasi',
                  message: 'Posisi tampil setelah perangkat mengirim '
                      'titik pertama.',
                  scrollable: false,
                )
              : _DetailMap(vehicle: vehicle, zones: zones),
        ),
        const SizedBox(height: AppSpacing.md),
        VehicleCard(vehicle: vehicle),
        if (location != null) ...[
          const SectionHeader('Telemetri'),
          GroupPanel(
            children: [
              KeyValueRow(
                'Kecepatan',
                '-',
                valueWidget: speed == null
                    ? const Text('-', style: AppText.metric)
                    : MetricText('${speed.round()}', unit: 'km/j'),
              ),
              KeyValueRow('Arah', heading == null ? '-' : headingLabel(heading)),
              KeyValueRow(
                'Koordinat',
                '${location.latitude.toStringAsFixed(5)}, '
                    '${location.longitude.toStringAsFixed(5)}',
              ),
              KeyValueRow('Diperbarui', timeAgo(location.updatedAt)),
            ],
          ),
        ],
        if (zones.isNotEmpty) ...[
          const SectionHeader('Zona geofence'),
          GroupPanel(
            children: [
              for (final zone in zones)
                AppListRow(
                  title: zone.name,
                  subtitle: zone.isActive
                      ? zone.type.label
                      : '${zone.type.label} · nonaktif',
                  trailing: Text(
                    zone.isPolygon
                        ? '${zone.polygon.length} titik'
                        : '${zone.radiusMeters} m',
                    style: AppText.metric,
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        OutlinedButton(
          onPressed: () => context.push('/vehicle/${vehicle.id}/history'),
          child: const Text('Riwayat perjalanan'),
        ),
      ],
    );
  }
}

class _DetailMap extends StatefulWidget {
  const _DetailMap({required this.vehicle, required this.zones});

  final Vehicle vehicle;
  final List<Geofence> zones;

  @override
  State<_DetailMap> createState() => _DetailMapState();
}

class _DetailMapState extends State<_DetailMap> {
  final _map = MapController();
  bool _isReady = false;

  LatLng get _point => LatLng(
        widget.vehicle.location!.latitude,
        widget.vehicle.location!.longitude,
      );

  @override
  void didUpdateWidget(_DetailMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previous = oldWidget.vehicle.location!;
    final next = widget.vehicle.location!;
    if (previous.latitude == next.latitude &&
        previous.longitude == next.longitude) {
      return;
    }
    // Peta mengikuti kendaraan setelah frame selesai digambar
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _isReady) _map.move(_point, _map.camera.zoom);
    });
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      mapController: _map,
      options: MapOptions(
        initialCenter: _point,
        initialZoom: 16,
        onMapReady: () => _isReady = true,
        // Hanya zoom, agar halaman tetap mudah digulir
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.pinchZoom | InteractiveFlag.doubleTapZoom,
        ),
      ),
      children: [
        mantauTileLayer(),
        ...geofenceLayers(widget.zones),
        MarkerLayer(
          markers: [
            Marker(
              point: _point,
              width: 110,
              height: 92,
              child: VehicleMarker(
                vehicle: widget.vehicle,
                isSelected: true,
                onTap: () {},
              ),
            ),
          ],
        ),
        mapAttribution(),
      ],
    );
  }
}
