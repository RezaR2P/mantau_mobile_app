import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/group_panel.dart';
import '../../../core/widgets/metric_text.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/map_attribution.dart';
import '../data/history_repository.dart';
import '../domain/trip.dart';
import 'history_format.dart';

typedef HistoryQuery = ({String vehicleId, String date});

final tripHistoryProvider =
    FutureProvider.autoDispose.family<TripHistory, HistoryQuery>(
  (ref, query) =>
      ref.watch(historyRepositoryProvider).fetch(query.vehicleId, query.date),
  retry: (_, _) => null,
);

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key, required this.vehicleId});

  final String vehicleId;

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  late DateTime _date = wibToday();
  String? _selectedTripId;

  HistoryQuery get _query =>
      (vehicleId: widget.vehicleId, date: toApiDate(_date));

  void _setDate(DateTime date) => setState(() {
        _date = date;
        _selectedTripId = null;
      });

  Future<void> _pickDate() async {
    final today = wibToday();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(_date.year, _date.month, _date.day),
      firstDate: DateTime(2020),
      lastDate: DateTime(today.year, today.month, today.day),
    );
    if (picked != null) _setDate(DateTime.utc(picked.year, picked.month, picked.day));
  }

  Future<void> _refresh() async {
    try {
      ref.invalidate(tripHistoryProvider(_query));
      await ref.read(tripHistoryProvider(_query).future);
    } catch (_) {
      // Pesan error sudah ditampilkan oleh layar
    }
  }

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(tripHistoryProvider(_query));
    final isToday = !_date.isBefore(wibToday());

    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Perjalanan')),
      body: SafeArea(
        child: Column(
          children: [
            _DateBar(
              date: _date,
              onPrevious: () =>
                  _setDate(_date.subtract(const Duration(days: 1))),
              onNext: isToday
                  ? null
                  : () => _setDate(_date.add(const Duration(days: 1))),
              onPick: _pickDate,
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refresh,
                child: history.when(
                  loading: () => ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      SizedBox(height: AppSpacing.xl),
                      Center(child: CircularProgressIndicator()),
                    ],
                  ),
                  error: (error, _) => _Message(
                    text: error is DioException &&
                            error.response?.statusCode == 404
                        ? 'Kendaraan tidak ditemukan'
                        : 'Gagal memuat riwayat',
                    action: OutlinedButton(
                      onPressed: () =>
                          ref.invalidate(tripHistoryProvider(_query)),
                      child: const Text('Coba lagi'),
                    ),
                  ),
                  data: _buildData,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildData(TripHistory history) {
    if (history.trips.isEmpty) {
      return const _Message(text: 'Tidak ada perjalanan pada tanggal ini');
    }

    // Perjalanan pertama dipilih sampai pengguna memilih yang lain
    final selected = history.trips.firstWhere(
      (trip) => trip.id == _selectedTripId,
      orElse: () => history.trips.first,
    );

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        _SummaryPanel(
          items: [
            ('Jarak', formatKm(history.totalDistanceKm), 'km'),
            ('Durasi', formatDuration(history.totalDurationMinutes), null),
            ('Kecepatan maks', '${history.maxSpeedKmh.round()}', 'km/j'),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          height: 260,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.panel,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.line),
          ),
          child: _RouteMap(
            // Peta dibuat ulang agar kamera menyesuaikan perjalanan terpilih
            key: ValueKey('${toApiDate(_date)}-${selected.id}'),
            trips: history.trips,
            selected: selected,
          ),
        ),
        const SectionHeader('Perjalanan'),
        GroupPanel(
          children: [
            for (final trip in history.trips)
              _TripRow(
                trip: trip,
                isSelected: trip.id == selected.id,
                onTap: () => setState(() => _selectedTripId = trip.id),
              ),
          ],
        ),
      ],
    );
  }
}

class _DateBar extends StatelessWidget {
  const _DateBar({
    required this.date,
    required this.onPrevious,
    required this.onNext,
    required this.onPick,
  });

  final DateTime date;
  final VoidCallback onPrevious;
  final VoidCallback? onNext;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Hari sebelumnya',
            icon: const Icon(PhosphorIconsRegular.caretLeft),
            onPressed: onPrevious,
          ),
          Expanded(
            child: TextButton.icon(
              onPressed: onPick,
              icon: const Icon(PhosphorIconsRegular.calendarBlank, size: 18),
              label: Text(formatDate(date)),
            ),
          ),
          IconButton(
            tooltip: 'Hari berikutnya',
            icon: const Icon(PhosphorIconsRegular.caretRight),
            onPressed: onNext,
          ),
        ],
      ),
    );
  }
}

class _RouteMap extends StatelessWidget {
  const _RouteMap({super.key, required this.trips, required this.selected});

  final List<Trip> trips;
  final Trip selected;

  List<LatLng> _line(Trip trip) =>
      [for (final p in trip.points) LatLng(p.latitude, p.longitude)];

  @override
  Widget build(BuildContext context) {
    final line = _line(selected);

    return FlutterMap(
      options: MapOptions(
        initialCameraFit: CameraFit.coordinates(
          coordinates: line,
          padding: const EdgeInsets.all(40),
          maxZoom: 17,
        ),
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
        PolylineLayer(
          polylines: [
            for (final trip in trips)
              if (trip.id != selected.id)
                Polyline(
                  points: _line(trip),
                  strokeWidth: 3,
                  color: AppColors.accent.withValues(alpha: 0.35),
                ),
            Polyline(
              points: line,
              strokeWidth: 5,
              color: AppColors.accent,
            ),
          ],
        ),
        MarkerLayer(
          markers: [
            Marker(
              point: line.first,
              width: 22,
              height: 22,
              child: const _EndPoint(color: AppColors.ink),
            ),
            Marker(
              point: line.last,
              width: 22,
              height: 22,
              child: const _EndPoint(color: AppColors.accentPressed),
            ),
          ],
        ),
        mapAttribution(),
      ],
    );
  }
}

class _EndPoint extends StatelessWidget {
  const _EndPoint({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.panel, width: 3),
      ),
    );
  }
}

/// Tiga angka ringkasan dalam satu panel, dipisah garis tegak tipis
class _SummaryPanel extends StatelessWidget {
  const _SummaryPanel({required this.items});

  /// (label, nilai, satuan)
  final List<(String, String, String?)> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const VerticalDivider(width: 1, color: AppColors.line),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.md, horizontal: AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(items[i].$1, style: AppText.label),
                      const SizedBox(height: AppSpacing.xs),
                      MetricText(items[i].$2, unit: items[i].$3),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Satu perjalanan. Yang terpilih diberi garis aksen di kiri dan latar lembut.
class _TripRow extends StatelessWidget {
  const _TripRow({
    required this.trip,
    required this.isSelected,
    required this.onTap,
  });

  final Trip trip;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: isSelected ? AppColors.accentSoft : AppColors.panel,
        child: InkWell(
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              children: [
                Container(
                  width: 3,
                  color: isSelected ? AppColors.accent : Colors.transparent,
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md, vertical: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${formatClock(trip.startTime)} - '
                                '${formatClock(trip.endTime)}',
                                style: AppText.metric,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Rata-rata ${trip.avgSpeedKmh.round()} · '
                                'maks ${trip.maxSpeedKmh.round()} km/j',
                                style: AppText.caption,
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            MetricText(formatKm(trip.distanceKm), unit: 'km'),
                            const SizedBox(height: 2),
                            Text(formatDuration(trip.durationMinutes),
                                style: AppText.caption),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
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
        Text(text, textAlign: TextAlign.center, style: AppText.body),
        if (action != null) ...[const SizedBox(height: AppSpacing.md), action!],
      ],
    );
  }
}
