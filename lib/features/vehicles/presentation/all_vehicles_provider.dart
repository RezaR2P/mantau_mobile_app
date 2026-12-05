import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/vehicle_repository.dart';
import '../domain/vehicle.dart';

/// Semua kendaraan sekaligus, untuk pilihan di form (geofence, perangkat)
final allVehiclesProvider = FutureProvider.autoDispose<List<Vehicle>>(
  (ref) async {
    final repository = ref.watch(vehicleRepositoryProvider);
    final vehicles = <Vehicle>[];
    var page = 1;
    var totalPages = 1;
    while (page <= totalPages) {
      final result = await repository.fetch(page: page, limit: 100);
      vehicles.addAll(result.vehicles);
      totalPages = result.totalPages;
      page++;
    }
    return vehicles;
  },
  retry: (_, _) => null,
);
