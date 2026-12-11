import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../vehicles/data/vehicle_repository.dart';
import '../../vehicles/domain/vehicle.dart';

class LiveVehicles {
  const LiveVehicles(this.vehicles, {this.isStale = false});

  final List<Vehicle> vehicles;

  /// true jika pembaruan terakhir gagal dan data yang tampil sudah lama
  final bool isStale;
}

class LiveMapController extends AsyncNotifier<LiveVehicles> {
  bool _isPolling = false;

  @override
  Future<LiveVehicles> build() async => LiveVehicles(await _fetchAll());

  Future<List<Vehicle>> _fetchAll() async {
    final repository = ref.read(vehicleRepositoryProvider);
    final vehicles = <Vehicle>[];
    var page = 1;
    int totalPages;

    do {
      final result = await repository.fetch(page: page, limit: 100);
      vehicles.addAll(result.vehicles);
      totalPages = result.totalPages;
      page++;
    } while (page <= totalPages);

    return vehicles;
  }

  /// Menerapkan posisi baru dari stream realtime tanpa memuat ulang
  void applyVehicle(Vehicle vehicle) {
    final current = state.value;
    if (current == null) return;

    final vehicles = [...current.vehicles];
    final index = vehicles.indexWhere((v) => v.id == vehicle.id);
    if (index < 0) {
      vehicles.add(vehicle);
    } else {
      vehicles[index] = vehicle;
    }
    state = AsyncData(LiveVehicles(vehicles));
  }

  Future<void> poll() async {
    if (_isPolling || state.isLoading) return;
    _isPolling = true;

    try {
      final vehicles = await _fetchAll();
      if (ref.mounted) state = AsyncData(LiveVehicles(vehicles));
    } catch (e) {
      debugPrint('Gagal memperbarui peta: $e');
      final current = state.value;
      if (ref.mounted && current != null) {
        state = AsyncData(LiveVehicles(current.vehicles, isStale: true));
      }
    } finally {
      _isPolling = false;
    }
  }
}

final liveMapProvider =
    AsyncNotifierProvider.autoDispose<LiveMapController, LiveVehicles>(
  LiveMapController.new,
  retry: (_, _) => null,
);
