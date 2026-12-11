import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/vehicle_repository.dart';
import '../domain/vehicle.dart';

typedef VehicleFilter = ({VehicleStatus? status, String search});

class VehicleFilterController extends Notifier<VehicleFilter> {
  @override
  VehicleFilter build() => (status: null, search: '');

  void setStatus(VehicleStatus? status) =>
      state = (status: status, search: state.search);

  void setSearch(String search) =>
      state = (status: state.status, search: search.trim());
}

final vehicleFilterProvider =
    NotifierProvider.autoDispose<VehicleFilterController, VehicleFilter>(
  VehicleFilterController.new,
);

class VehicleListState {
  const VehicleListState({
    required this.vehicles,
    required this.page,
    required this.totalPages,
    required this.total,
    this.isLoadingMore = false,
    this.loadMoreFailed = false,
  });

  final List<Vehicle> vehicles;
  final int page;
  final int totalPages;
  final int total;
  final bool isLoadingMore;
  final bool loadMoreFailed;

  bool get hasMore => page < totalPages;

  VehicleListState withStatus({bool loading = false, bool failed = false}) =>
      VehicleListState(
        vehicles: vehicles,
        page: page,
        totalPages: totalPages,
        total: total,
        isLoadingMore: loading,
        loadMoreFailed: failed,
      );
}

class VehicleListController extends AsyncNotifier<VehicleListState> {
  @override
  Future<VehicleListState> build() async {
    final filter = ref.watch(vehicleFilterProvider);
    final result = await ref
        .watch(vehicleRepositoryProvider)
        .fetch(status: filter.status, search: filter.search);

    return VehicleListState(
      vehicles: result.vehicles,
      page: result.page,
      totalPages: result.totalPages,
      total: result.total,
    );
  }

  /// Menerapkan perubahan satu kendaraan dari stream realtime.
  /// Kendaraan yang belum termuat diabaikan; muncul saat daftar dimuat ulang.
  void applyVehicle(Vehicle vehicle) {
    final current = state.value;
    if (current == null || current.isLoadingMore) return;

    final index = current.vehicles.indexWhere((v) => v.id == vehicle.id);
    if (index < 0) return;

    final filter = ref.read(vehicleFilterProvider);
    final vehicles = [...current.vehicles];
    var total = current.total;

    if (filter.status != null && vehicle.status != filter.status) {
      // Status berubah sehingga tidak lagi cocok dengan filter
      vehicles.removeAt(index);
      total -= 1;
    } else {
      vehicles[index] = vehicle;
    }

    state = AsyncData(VehicleListState(
      vehicles: vehicles,
      page: current.page,
      totalPages: current.totalPages,
      total: total,
      loadMoreFailed: current.loadMoreFailed,
    ));
  }

  /// Memuat halaman pertama secara diam-diam, hanya jika belum memuat halaman lain
  Future<void> refreshSilently() async {
    final current = state.value;
    if (state.isLoading ||
        current == null ||
        current.isLoadingMore ||
        current.page > 1) {
      return;
    }

    try {
      final filter = ref.read(vehicleFilterProvider);
      final result = await ref
          .read(vehicleRepositoryProvider)
          .fetch(status: filter.status, search: filter.search);
      if (!ref.mounted || state.isLoading || state.value != current) return;

      state = AsyncData(VehicleListState(
        vehicles: result.vehicles,
        page: result.page,
        totalPages: result.totalPages,
        total: result.total,
      ));
    } catch (e) {
      debugPrint('Gagal memperbarui daftar kendaraan: $e');
    }
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (state.isLoading ||
        current == null ||
        current.isLoadingMore ||
        !current.hasMore) {
      return;
    }

    final filter = ref.read(vehicleFilterProvider);
    final pending = current.withStatus(loading: true);
    state = AsyncData(pending);

    try {
      final result = await ref.read(vehicleRepositoryProvider).fetch(
            status: filter.status,
            search: filter.search,
            page: current.page + 1,
          );
      // Abaikan hasil lama jika filter berubah atau daftar dimuat ulang
      if (!ref.mounted || state.isLoading || state.value != pending) return;

      final knownIds = current.vehicles.map((v) => v.id).toSet();
      state = AsyncData(VehicleListState(
        vehicles: [
          ...current.vehicles,
          ...result.vehicles.where((v) => !knownIds.contains(v.id)),
        ],
        page: result.page,
        totalPages: result.totalPages,
        total: result.total,
      ));
    } catch (e) {
      debugPrint('Gagal memuat halaman berikutnya: $e');
      if (!ref.mounted || state.isLoading || state.value != pending) return;
      state = AsyncData(current.withStatus(failed: true));
    }
  }
}

final vehicleListProvider = AsyncNotifierProvider.autoDispose<
    VehicleListController, VehicleListState>(
  VehicleListController.new,
  retry: (_, _) => null,
);
