import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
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
      body = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(isNotFound
                ? 'Kendaraan tidak ditemukan'
                : 'Gagal memuat detail kendaraan'),
            const SizedBox(height: AppSpacing.md),
            if (!isNotFound)
              TextButton(
                onPressed: () => ref.invalidate(provider),
                child: const Text('Coba lagi'),
              ),
          ],
        ),
      );
    } else {
      body = const Center(child: CircularProgressIndicator());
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
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        if (isStale) ...[
          const Text('Pembaruan gagal, data mungkin sudah lama',
              textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.sm),
        ],
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: SizedBox(
            height: 240,
            child: location == null
                ? const ColoredBox(
                    color: AppColors.brand50,
                    child: Center(child: Text('Belum ada data lokasi')),
                  )
                : _DetailMap(vehicle: vehicle, zones: zones),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        VehicleCard(vehicle: vehicle),
        if (location != null) ...[
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _Metric(
                  icon: LucideIcons.gauge,
                  label: 'Kecepatan',
                  value: speed == null ? '-' : '${speed.round()} km/jam',
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _Metric(
                  icon: LucideIcons.navigation,
                  label: 'Arah',
                  value: heading == null ? '-' : headingLabel(heading),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _Metric(
            icon: LucideIcons.mapPin,
            label: 'Koordinat',
            value: '${location.latitude.toStringAsFixed(5)}, '
                '${location.longitude.toStringAsFixed(5)}',
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        OutlinedButton.icon(
          onPressed: () => context.push('/vehicle/${vehicle.id}/history'),
          icon: const Icon(LucideIcons.history),
          label: const Text('Riwayat perjalanan'),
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
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'me.ezaa.mantau',
        ),
        ...geofenceLayers(widget.zones),
        MarkerLayer(
          markers: [
            Marker(
              point: _point,
              width: 56,
              height: 56,
              child: VehicleMarker(
                vehicle: widget.vehicle,
                isSelected: true,
                onTap: () {},
              ),
            ),
          ],
        ),
        const SimpleAttributionWidget(
          source: Text('OpenStreetMap contributors'),
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.icon, required this.label, required this.value});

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
      child: Column(
        children: [
          Icon(icon, color: AppColors.brand500),
          const SizedBox(height: AppSpacing.sm),
          Text(value,
              textAlign: TextAlign.center,
              style: text.titleLarge?.copyWith(fontSize: 16)),
          Text(label, style: text.labelMedium),
        ],
      ),
    );
  }
}
