import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../domain/vehicle.dart';
import 'vehicle_card.dart';
import 'vehicle_list_controller.dart';

class VehicleListScreen extends ConsumerStatefulWidget {
  const VehicleListScreen({super.key});

  @override
  ConsumerState<VehicleListScreen> createState() => _VehicleListScreenState();
}

class _VehicleListScreenState extends ConsumerState<VehicleListScreen> {
  final _search = TextEditingController();
  Timer? _debounce;

  // Filter alert belum didukung backend
  static const _statuses = [
    null,
    VehicleStatus.active,
    VehicleStatus.idle,
    VehicleStatus.offline,
  ];

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      ref.read(vehicleFilterProvider.notifier).setSearch(value);
    });
  }

  Future<void> _refresh() async {
    try {
      ref.invalidate(vehicleListProvider);
      await ref.read(vehicleListProvider.future);
    } catch (_) {
      // Pesan error sudah ditampilkan oleh daftar
    }
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(vehicleFilterProvider);
    final list = ref.watch(vehicleListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kendaraan'),
        actions: [
          IconButton(
            tooltip: 'Tambah kendaraan',
            icon: const Icon(LucideIcons.plus),
            onPressed: () => context.push('/add-vehicle'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: TextField(
              controller: _search,
              onChanged: _onSearchChanged,
              maxLength: 100,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Cari nama atau plat',
                prefixIcon: Icon(LucideIcons.search),
                counterText: '',
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                for (final status in _statuses)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: ChoiceChip(
                      label: Text(status?.label ?? 'Semua'),
                      selected: filter.status == status,
                      showCheckmark: false,
                      onSelected: (_) => ref
                          .read(vehicleFilterProvider.notifier)
                          .setStatus(status),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: list.when(
                skipLoadingOnRefresh: true,
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => _Message(
                  text: 'Gagal memuat kendaraan',
                  action: OutlinedButton(
                    onPressed: () => ref.invalidate(vehicleListProvider),
                    child: const Text('Coba lagi'),
                  ),
                ),
                data: _buildList,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(VehicleListState data) {
    if (data.vehicles.isEmpty) {
      return const _Message(text: 'Tidak ada kendaraan yang sesuai');
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: data.vehicles.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) {
        if (index < data.vehicles.length) {
          final vehicle = data.vehicles[index];
          return VehicleCard(
            vehicle: vehicle,
            onTap: () => context.push('/vehicle/${vehicle.id}'),
          );
        }
        if (!data.hasMore) {
          return Center(child: Text('${data.total} kendaraan'));
        }
        if (data.isLoadingMore) {
          return const Center(child: CircularProgressIndicator());
        }
        return OutlinedButton(
          onPressed: () => ref.read(vehicleListProvider.notifier).loadMore(),
          child: Text(
            data.loadMoreFailed
                ? 'Gagal memuat, coba lagi'
                : 'Muat lebih banyak',
          ),
        );
      },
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
