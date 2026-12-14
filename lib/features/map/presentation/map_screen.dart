import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/realtime/realtime_badge.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/map_attribution.dart';
import '../../geofence/domain/geofence.dart';
import '../../geofence/presentation/geofence_layers.dart';
import '../../geofence/presentation/geofence_list_screen.dart';
import '../../vehicles/domain/vehicle.dart';
import '../../vehicles/presentation/vehicle_card.dart';
import 'map_controller.dart';
import 'vehicle_marker.dart';

const _jakarta = LatLng(-6.2088, 106.8456);

LatLng _toPoint(VehicleLocation location) =>
    LatLng(location.latitude, location.longitude);

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final _map = MapController();
  String? _selectedId;
  String _search = '';
  bool _showZones = false;

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  void _select(Vehicle vehicle) {
    setState(() => _selectedId = vehicle.id);
    _map.move(_toPoint(vehicle.location!), 16);
  }

  void _showAll(List<Vehicle> vehicles) {
    if (vehicles.isEmpty) return;
    _map.fitCamera(_fit(vehicles));
  }

  CameraFit _fit(List<Vehicle> vehicles) => CameraFit.coordinates(
        coordinates: [for (final v in vehicles) _toPoint(v.location!)],
        padding: const EdgeInsets.fromLTRB(48, 120, 48, 160),
        maxZoom: 16,
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Peta'), actions: const [RealtimeBadge()]),
      body: ref.watch(liveMapProvider).when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Gagal memuat peta kendaraan'),
                  const SizedBox(height: AppSpacing.md),
                  TextButton(
                    onPressed: () => ref.invalidate(liveMapProvider),
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
            data: _buildMap,
          ),
    );
  }

  Widget _buildMap(LiveVehicles live) {
    // Hanya kendaraan yang sudah punya lokasi yang bisa ditampilkan
    final located = live.vehicles.where((v) => v.location != null).toList();
    final keyword = _search.toLowerCase();
    final visible = located
        .where((v) =>
            v.name.toLowerCase().contains(keyword) ||
            v.plateNumber.toLowerCase().contains(keyword))
        .toList();
    final selected = visible.where((v) => v.id == _selectedId).firstOrNull;
    // Zona hanya dimuat saat tombol Zona dinyalakan
    final zones = _showZones
        ? ref.watch(geofenceListProvider).value ?? const <Geofence>[]
        : const <Geofence>[];

    String? notice;
    if (live.isStale) {
      notice = 'Pembaruan gagal, posisi mungkin sudah lama';
    } else if (located.isEmpty) {
      notice = 'Belum ada kendaraan dengan data lokasi';
    } else if (visible.isEmpty) {
      notice = 'Kendaraan tidak ditemukan';
    }

    return Stack(
      children: [
        FlutterMap(
          mapController: _map,
          options: MapOptions(
            initialCenter: _jakarta,
            initialZoom: 12,
            initialCameraFit: located.isEmpty ? null : _fit(located),
            // Peta tidak diputar agar utara selalu di atas
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
            onTap: (_, _) {
              FocusScope.of(context).unfocus();
              setState(() => _selectedId = null);
            },
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'me.ezaa.mantau',
            ),
            ...geofenceLayers(zones),
            MarkerLayer(
              markers: [
                // Kendaraan terpilih digambar terakhir agar berada di atas
                for (final vehicle in [
                  ...visible.where((v) => v.id != selected?.id),
                  ?selected,
                ])
                  Marker(
                    key: ValueKey(vehicle.id),
                    point: _toPoint(vehicle.location!),
                    width: 56,
                    height: 56,
                    child: VehicleMarker(
                      vehicle: vehicle,
                      isSelected: vehicle.id == selected?.id,
                      onTap: () => _select(vehicle),
                    ),
                  ),
              ],
            ),
            mapAttribution(alignment: Alignment.bottomLeft),
          ],
        ),
        Positioned(
          top: AppSpacing.md,
          left: AppSpacing.md,
          right: AppSpacing.md,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                initialValue: _search,
                textInputAction: TextInputAction.search,
                onChanged: (value) => setState(() => _search = value.trim()),
                onFieldSubmitted: (_) {
                  // Dihitung dari state terbaru
                  final vehicles = ref.read(liveMapProvider).value?.vehicles;
                  final match = vehicles
                      ?.where((v) =>
                          v.location != null &&
                          (v.name.toLowerCase().contains(
                                  _search.toLowerCase()) ||
                              v.plateNumber
                                  .toLowerCase()
                                  .contains(_search.toLowerCase())))
                      .firstOrNull;
                  if (match != null) _select(match);
                },
                decoration: const InputDecoration(
                  fillColor: Color(0xF2FFFFFF),
                  hintText: 'Cari nama atau plat',
                  prefixIcon: Icon(PhosphorIconsRegular.magnifyingGlass),
                ),
              ),
              if (notice != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Material(
                  color: AppColors.panel,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: Text(notice, textAlign: TextAlign.center),
                  ),
                ),
              ],
            ],
          ),
        ),
        Positioned(
          left: AppSpacing.md,
          right: AppSpacing.md,
          bottom: AppSpacing.xl,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              FloatingActionButton.small(
                elevation: 0,
                highlightElevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  side: const BorderSide(color: AppColors.line),
                ),
                heroTag: 'show-zones',
                tooltip: _showZones ? 'Sembunyikan zona' : 'Tampilkan zona geofence',
                backgroundColor:
                    _showZones ? AppColors.accent : AppColors.panel,
                foregroundColor:
                    _showZones ? AppColors.onAccent : AppColors.accent,
                onPressed: () => setState(() => _showZones = !_showZones),
                child: const Icon(PhosphorIconsRegular.mapPin),
              ),
              const SizedBox(height: AppSpacing.sm),
              FloatingActionButton.small(
                elevation: 0,
                highlightElevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  side: const BorderSide(color: AppColors.line),
                ),
                heroTag: 'show-all',
                tooltip: 'Tampilkan semua kendaraan',
                backgroundColor: AppColors.panel,
                foregroundColor: AppColors.accent,
                onPressed: () {
                  setState(() => _selectedId = null);
                  _showAll(visible);
                },
                child: const Icon(PhosphorIconsRegular.crosshair),
              ),
              if (selected != null) ...[
                const SizedBox(height: AppSpacing.sm),
                VehicleCard(
                  vehicle: selected,
                  onTap: () => context.push('/vehicle/${selected.id}'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
