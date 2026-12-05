import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/labeled_text_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../../vehicles/data/vehicle_repository.dart';
import '../../vehicles/domain/vehicle.dart';
import '../data/geofence_repository.dart';
import '../domain/geofence.dart';
import 'geofence_list_screen.dart';

const _jakarta = LatLng(-6.2088, 106.8456);

/// Semua kendaraan, untuk dipilih sebagai peserta geofence
final _allVehiclesProvider = FutureProvider.autoDispose<List<Vehicle>>(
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

/// [geofenceId] kosong berarti membuat geofence baru
class GeofenceFormScreen extends ConsumerWidget {
  const GeofenceFormScreen({super.key, this.geofenceId});

  final String? geofenceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (geofenceId == null) return const _GeofenceForm();

    final list = ref.watch(geofenceListProvider);
    final items = list.value;

    Widget message(String text, {Widget? action}) => Scaffold(
          appBar: AppBar(title: const Text('Ubah Geofence')),
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(text),
                if (action != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  action,
                ],
              ],
            ),
          ),
        );

    if (items != null) {
      final initial = items.where((item) => item.id == geofenceId).firstOrNull;
      return initial == null
          ? message('Geofence tidak ditemukan')
          : _GeofenceForm(initial: initial);
    }
    if (list.hasError) {
      return message(
        'Gagal memuat geofence',
        action: TextButton(
          onPressed: () => ref.invalidate(geofenceListProvider),
          child: const Text('Coba lagi'),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Ubah Geofence')),
      body: const Center(child: CircularProgressIndicator()),
    );
  }
}

class _GeofenceForm extends ConsumerStatefulWidget {
  const _GeofenceForm({this.initial});

  final Geofence? initial;

  @override
  ConsumerState<_GeofenceForm> createState() => _GeofenceFormState();
}

class _GeofenceFormState extends ConsumerState<_GeofenceForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _radius = TextEditingController(
      text: '${widget.initial?.radiusMeters ?? 500}');
  late GeofenceType _type = widget.initial?.type ?? GeofenceType.both;
  late bool _isActive = widget.initial?.isActive ?? true;
  late final Set<String> _vehicleIds = {...?widget.initial?.vehicleIds};
  late LatLng? _center = widget.initial == null
      ? null
      : LatLng(widget.initial!.latitude, widget.initial!.longitude);
  bool _showCenterError = false;
  bool _isSaving = false;
  String? _error;

  bool get _isEditing => widget.initial != null;

  @override
  void dispose() {
    _name.dispose();
    _radius.dispose();
    super.dispose();
  }

  int? get _radiusValue => int.tryParse(_radius.text.trim());

  String? _validateName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Nama wajib diisi';
    if (name.length > 100) return 'Nama maksimal 100 karakter';
    return null;
  }

  String? _validateRadius(String? value) {
    final radius = int.tryParse(value?.trim() ?? '');
    if (radius == null) return 'Radius harus berupa angka';
    if (radius < 50 || radius > 50000) return 'Radius 50 sampai 50.000 meter';
    return null;
  }

  Future<void> _save() async {
    if (_isSaving) return;
    final valid = _formKey.currentState!.validate();
    setState(() => _showCenterError = _center == null);
    final center = _center;
    if (!valid || center == null) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isSaving = true;
      _error = null;
    });

    final geofence = Geofence(
      id: widget.initial?.id ?? '',
      name: _name.text.trim(),
      latitude: center.latitude,
      longitude: center.longitude,
      radiusMeters: _radiusValue!,
      type: _type,
      isActive: _isActive,
      vehicleIds: _vehicleIds.toList(),
    );

    try {
      final repository = ref.read(geofenceRepositoryProvider);
      if (_isEditing) {
        await repository.update(geofence);
      } else {
        await repository.create(geofence);
      }
      ref.invalidate(geofenceListProvider);
      if (mounted) context.pop();
    } on GeofenceFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      debugPrint('Gagal menyimpan geofence: $e');
      if (mounted) setState(() => _error = 'Terjadi kesalahan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus geofence?'),
        content: Text('"${widget.initial!.name}" akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await ref.read(geofenceRepositoryProvider).delete(widget.initial!.id);
      ref.invalidate(geofenceListProvider);
      if (mounted) context.pop();
    } on GeofenceFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final vehicles = ref.watch(_allVehiclesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Ubah Geofence' : 'Geofence Baru'),
        actions: [
          if (_isEditing)
            IconButton(
              tooltip: 'Hapus',
              icon: const Icon(LucideIcons.trash2),
              onPressed: _isSaving ? null : _delete,
            ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              LabeledTextField(
                label: 'Nama',
                hint: 'Contoh: Area Kantor',
                controller: _name,
                enabled: !_isSaving,
                textInputAction: TextInputAction.next,
                validator: _validateName,
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Titik pusat', style: text.labelMedium),
              const SizedBox(height: AppSpacing.sm),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.card),
                child: SizedBox(
                  height: 280,
                  child: _PickerMap(
                    center: _center,
                    radiusMeters: _radiusValue,
                    onPick: _isSaving
                        ? null
                        : (point) => setState(() {
                              _center = point;
                              _showCenterError = false;
                            }),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(
                  _showCenterError
                      ? 'Ketuk peta untuk menentukan titik pusat'
                      : _center == null
                          ? 'Ketuk peta untuk menentukan titik pusat'
                          : '${_center!.latitude.toStringAsFixed(5)}, '
                              '${_center!.longitude.toStringAsFixed(5)}',
                  style: text.labelMedium?.copyWith(
                    color: _showCenterError ? AppColors.statusAlert : null,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              LabeledTextField(
                label: 'Radius (meter)',
                controller: _radius,
                enabled: !_isSaving,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                // Lingkaran di peta mengikuti angka yang diketik
                onChanged: (_) => setState(() {}),
                validator: _validateRadius,
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Beri notifikasi saat kendaraan', style: text.labelMedium),
              const SizedBox(height: AppSpacing.sm),
              SegmentedButton<GeofenceType>(
                showSelectedIcon: false,
                segments: [
                  for (final type in GeofenceType.values)
                    ButtonSegment(value: type, label: Text(type.label)),
                ],
                selected: {_type},
                onSelectionChanged: _isSaving
                    ? null
                    : (selection) => setState(() => _type = selection.first),
              ),
              const SizedBox(height: AppSpacing.md),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Aktif'),
                value: _isActive,
                onChanged:
                    _isSaving ? null : (value) => setState(() => _isActive = value),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text('Kendaraan', style: text.labelMedium),
              vehicles.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(AppSpacing.md),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, _) => Column(
                  children: [
                    const Text('Gagal memuat kendaraan'),
                    TextButton(
                      onPressed: () => ref.invalidate(_allVehiclesProvider),
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
                data: (items) => items.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                        child: Text('Belum ada kendaraan'),
                      )
                    : Column(
                        children: [
                          for (final vehicle in items)
                            CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              controlAffinity: ListTileControlAffinity.leading,
                              title: Text(vehicle.name),
                              subtitle: Text(vehicle.plateNumber),
                              value: _vehicleIds.contains(vehicle.id),
                              onChanged: _isSaving
                                  ? null
                                  : (checked) => setState(() {
                                        if (checked ?? false) {
                                          _vehicleIds.add(vehicle.id);
                                        } else {
                                          _vehicleIds.remove(vehicle.id);
                                        }
                                      }),
                            ),
                        ],
                      ),
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(_error!,
                    style: text.bodyMedium
                        ?.copyWith(color: AppColors.statusAlert)),
              ],
              const SizedBox(height: AppSpacing.lg),
              PrimaryButton(
                label: 'Simpan',
                isLoading: _isSaving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerMap extends StatelessWidget {
  const _PickerMap({
    required this.center,
    required this.radiusMeters,
    required this.onPick,
  });

  final LatLng? center;
  final int? radiusMeters;
  final ValueChanged<LatLng>? onPick;

  @override
  Widget build(BuildContext context) {
    final point = center;
    final radius = radiusMeters;

    return FlutterMap(
      options: MapOptions(
        initialCenter: point ?? _jakarta,
        initialZoom: point == null ? 12 : 15,
        onTap: onPick == null ? null : (_, tapped) => onPick!(tapped),
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'me.ezaa.mantau',
        ),
        if (point != null && radius != null && radius > 0)
          CircleLayer(
            circles: [
              CircleMarker(
                point: point,
                radius: radius.toDouble(),
                useRadiusInMeter: true,
                color: AppColors.brand500.withValues(alpha: 0.2),
                borderColor: AppColors.brand600,
                borderStrokeWidth: 2,
              ),
            ],
          ),
        if (point != null)
          MarkerLayer(
            markers: [
              Marker(
                point: point,
                width: 20,
                height: 20,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.brand600,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.surface, width: 3),
                  ),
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
