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
import '../../vehicles/domain/vehicle.dart';
import '../../vehicles/presentation/all_vehicles_provider.dart';
import '../data/geofence_repository.dart';
import '../domain/geofence.dart';
import '../domain/geofence_geometry.dart';
import 'geofence_list_screen.dart';

const _jakarta = LatLng(-6.2088, 106.8456);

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
  final _map = MapController();
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _radius = TextEditingController(
      text: '${widget.initial?.radiusMeters ?? 500}');
  late GeofenceShape _shape = widget.initial?.shape ?? GeofenceShape.circle;
  late GeofenceType _type = widget.initial?.type ?? GeofenceType.both;
  late bool _isActive = widget.initial?.isActive ?? true;
  late final Set<String> _vehicleIds = {...?widget.initial?.vehicleIds};

  // Lingkaran
  late LatLng? _center = widget.initial == null || widget.initial!.isPolygon
      ? null
      : LatLng(widget.initial!.latitude, widget.initial!.longitude);

  // Poligon. _history menyimpan keadaan sebelum tiap perubahan untuk Urungkan.
  late final List<LatLng> _points = [...?widget.initial?.polygon];
  final List<List<LatLng>> _history = [];
  int? _selected;

  // Ketukan pada titik juga bisa sampai ke peta; abaikan sebentar sesudahnya
  DateTime _ignoreMapTapUntil = DateTime.fromMillisecondsSinceEpoch(0);

  bool _mapReady = false;
  bool _didAutoCenter = false;
  bool _showAreaError = false;
  bool _isSaving = false;
  String? _error;

  bool get _isEditing => widget.initial != null;
  bool get _isPolygon => _shape == GeofenceShape.polygon;

  @override
  void dispose() {
    _name.dispose();
    _radius.dispose();
    _map.dispose();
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

  /// Posisi terakhir kendaraan pertama yang punya lokasi, untuk titik awal peta
  LatLng? _vehicleStart(List<Vehicle>? vehicles) {
    final location =
        vehicles?.where((v) => v.location != null).firstOrNull?.location;
    return location == null
        ? null
        : LatLng(location.latitude, location.longitude);
  }

  bool get _hasGeometry => _center != null || _points.isNotEmpty;

  // ---- Poligon ----

  void _pushHistory() {
    _history.add(List.of(_points));
    if (_history.length > 50) _history.removeAt(0);
  }

  void _onMapTap(LatLng point) {
    if (_isSaving || DateTime.now().isBefore(_ignoreMapTapUntil)) return;

    if (!_isPolygon) {
      setState(() {
        _center = point;
        _showAreaError = false;
      });
      return;
    }

    final selected = _selected;
    if (selected == null && _points.length >= maxPolygonPoints) {
      setState(() => _error = 'Maksimal $maxPolygonPoints titik');
      return;
    }
    _pushHistory();
    setState(() {
      if (selected == null) {
        _points.add(point);
      } else {
        // Titik terpilih dipindah ke tempat yang diketuk
        _points[selected] = point;
        _selected = null;
      }
      _showAreaError = false;
      _error = null;
    });
  }

  void _onPointTap(int index) {
    if (_isSaving) return;
    _ignoreMapTapUntil = DateTime.now().add(const Duration(milliseconds: 300));
    setState(() => _selected = _selected == index ? null : index);
  }

  void _removePoint(int index) {
    _ignoreMapTapUntil = DateTime.now().add(const Duration(milliseconds: 300));
    _pushHistory();
    setState(() {
      _points.removeAt(index);
      _selected = null;
    });
  }

  void _undo() {
    if (_history.isEmpty) return;
    setState(() {
      _points
        ..clear()
        ..addAll(_history.removeLast());
      _selected = null;
    });
  }

  void _clearPoints() {
    if (_points.isEmpty) return;
    _pushHistory();
    setState(() {
      _points.clear();
      _selected = null;
    });
  }

  // ---- Simpan dan hapus ----

  Future<void> _save() async {
    if (_isSaving) return;
    final valid = _formKey.currentState!.validate();

    final String? areaProblem;
    if (_isPolygon) {
      areaProblem = polygonProblem(_points);
    } else {
      areaProblem = _center == null ? 'Ketuk peta untuk menentukan titik pusat' : null;
    }
    setState(() => _showAreaError = areaProblem != null);
    if (!valid || areaProblem != null) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isSaving = true;
      _error = null;
    });

    final Geofence geofence;
    if (_isPolygon) {
      // Pusat dan radius tidak dikirim; server menghitung dari titik sudut
      final middle = meanPoint(_points);
      geofence = Geofence(
        id: widget.initial?.id ?? '',
        name: _name.text.trim(),
        latitude: middle.latitude,
        longitude: middle.longitude,
        radiusMeters: 0,
        type: _type,
        isActive: _isActive,
        vehicleIds: _vehicleIds.toList(),
        shape: GeofenceShape.polygon,
        polygon: List.of(_points),
      );
    } else {
      final center = _center!;
      geofence = Geofence(
        id: widget.initial?.id ?? '',
        name: _name.text.trim(),
        latitude: center.latitude,
        longitude: center.longitude,
        radiusMeters: _radiusValue!,
        type: _type,
        isActive: _isActive,
        vehicleIds: _vehicleIds.toList(),
      );
    }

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

  // ---- Tampilan ----

  /// Keterangan di bawah peta sesuai bentuk dan keadaan gambar
  ({String text, bool isProblem}) _mapNote() {
    if (!_isPolygon) {
      final center = _center;
      if (center == null) {
        return (
          text: 'Ketuk peta untuk menentukan titik pusat',
          isProblem: _showAreaError,
        );
      }
      return (
        text: '${center.latitude.toStringAsFixed(5)}, '
            '${center.longitude.toStringAsFixed(5)}',
        isProblem: false,
      );
    }

    final selected = _selected;
    if (selected != null) {
      return (
        text: 'Titik ${selected + 1} dipilih. Ketuk peta untuk memindahkannya, '
            'atau ketuk titiknya lagi untuk membatalkan.',
        isProblem: false,
      );
    }
    if (_points.isEmpty) {
      return (
        text: 'Ketuk peta untuk menambah titik sudut area',
        isProblem: _showAreaError,
      );
    }

    final problem = polygonProblem(_points);
    final summary = _points.length >= 3
        ? '${_points.length} titik · luas ${formatArea(polygonAreaSqm(_points))}'
        : '${_points.length} titik';
    if (problem != null && (_points.length >= 3 || _showAreaError)) {
      return (text: '$summary\n$problem', isProblem: true);
    }
    return (
      text: '$summary\nKetuk titik untuk memilih, tahan lama untuk menghapus.',
      isProblem: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final vehicles = ref.watch(allVehiclesProvider);

    // Daftar kendaraan bisa tiba sesudah peta tampil; arahkan peta ke sana
    // selama pengguna belum menggambar apa pun.
    ref.listen<AsyncValue<List<Vehicle>>>(allVehiclesProvider, (_, next) {
      if (_didAutoCenter || !_mapReady || _isEditing || _hasGeometry) return;
      final start = _vehicleStart(next.value);
      if (start == null) return;
      _didAutoCenter = true;
      _map.move(start, 15);
    });

    final note = _mapNote();
    final initialPolygon = widget.initial?.isPolygon == true
        ? widget.initial!.polygon
        : null;
    final vehicleStart = _vehicleStart(vehicles.value);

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
              Text('Bentuk area', style: text.labelMedium),
              const SizedBox(height: AppSpacing.sm),
              SegmentedButton<GeofenceShape>(
                showSelectedIcon: false,
                segments: [
                  for (final shape in GeofenceShape.values)
                    ButtonSegment(value: shape, label: Text(shape.label)),
                ],
                selected: {_shape},
                onSelectionChanged: _isSaving
                    ? null
                    : (selection) => setState(() {
                          _shape = selection.first;
                          _selected = null;
                          _showAreaError = false;
                          _error = null;
                        }),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(_isPolygon ? 'Gambar area' : 'Titik pusat',
                  style: text.labelMedium),
              const SizedBox(height: AppSpacing.sm),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.card),
                child: SizedBox(
                  height: _isPolygon ? 340 : 280,
                  child: _PickerMap(
                    controller: _map,
                    shape: _shape,
                    center: _center,
                    radiusMeters: _radiusValue,
                    points: _points,
                    selected: _selected,
                    hasProblem: _points.length >= 3 &&
                        polygonProblem(_points) != null,
                    startPoint: vehicleStart,
                    fitPoints: initialPolygon,
                    onReady: () => _mapReady = true,
                    onTap: _onMapTap,
                    onPointTap: _onPointTap,
                    onPointLongPress: _removePoint,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(
                  note.text,
                  style: text.labelMedium?.copyWith(
                    color: note.isProblem ? AppColors.statusAlert : null,
                  ),
                ),
              ),
              if (_isPolygon) ...[
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    OutlinedButton(
                      onPressed:
                          _isSaving || _history.isEmpty ? null : _undo,
                      child: const Text('Urungkan'),
                    ),
                    if (_selected != null)
                      OutlinedButton(
                        onPressed:
                            _isSaving ? null : () => _removePoint(_selected!),
                        child: Text('Hapus titik ${_selected! + 1}'),
                      ),
                    OutlinedButton(
                      onPressed:
                          _isSaving || _points.isEmpty ? null : _clearPoints,
                      child: const Text('Hapus semua'),
                    ),
                  ],
                ),
              ],
              if (!_isPolygon) ...[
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
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    for (final meters in const [100, 250, 500, 1000])
                      ActionChip(
                        label: Text('$meters m'),
                        onPressed: _isSaving
                            ? null
                            : () => setState(() => _radius.text = '$meters'),
                      ),
                  ],
                ),
              ],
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
                      onPressed: () => ref.invalidate(allVehiclesProvider),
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
    required this.controller,
    required this.shape,
    required this.center,
    required this.radiusMeters,
    required this.points,
    required this.selected,
    required this.hasProblem,
    required this.startPoint,
    required this.fitPoints,
    required this.onReady,
    required this.onTap,
    required this.onPointTap,
    required this.onPointLongPress,
  });

  final MapController controller;
  final GeofenceShape shape;
  final LatLng? center;
  final int? radiusMeters;
  final List<LatLng> points;
  final int? selected;
  final bool hasProblem;

  /// Titik awal peta bila belum ada gambar (posisi kendaraan)
  final LatLng? startPoint;

  /// Poligon yang sedang diubah; peta dizoom supaya seluruhnya terlihat
  final List<LatLng>? fitPoints;
  final VoidCallback onReady;
  final ValueChanged<LatLng> onTap;
  final ValueChanged<int> onPointTap;
  final ValueChanged<int> onPointLongPress;

  @override
  Widget build(BuildContext context) {
    final point = center;
    final radius = radiusMeters;
    final isPolygon = shape == GeofenceShape.polygon;
    final lineColor = hasProblem ? AppColors.alert : AppColors.accent;
    final fit = fitPoints;

    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: point ?? startPoint ?? _jakarta,
        initialZoom: point != null
            ? 15
            : startPoint != null
                ? 15
                : 12,
        initialCameraFit: fit != null && fit.length >= 3
            ? CameraFit.coordinates(
                coordinates: fit,
                padding: const EdgeInsets.all(40),
                maxZoom: 17,
              )
            : null,
        onMapReady: onReady,
        onTap: (_, tapped) => onTap(tapped),
        // Tanpa zoom ketuk-ganda: dua ketukan cepat akan menjadi dua titik
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all &
              ~InteractiveFlag.rotate &
              ~InteractiveFlag.doubleTapZoom,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'me.ezaa.mantau',
        ),
        if (!isPolygon && point != null && radius != null && radius > 0)
          CircleLayer(
            circles: [
              CircleMarker(
                point: point,
                radius: radius.toDouble(),
                useRadiusInMeter: true,
                color: AppColors.accent.withValues(alpha: 0.15),
                borderColor: AppColors.accent,
                borderStrokeWidth: 2,
              ),
            ],
          ),
        if (isPolygon && points.length == 2)
          PolylineLayer(
            polylines: [
              Polyline(points: points, color: lineColor, strokeWidth: 2),
            ],
          ),
        if (isPolygon && points.length >= 3)
          PolygonLayer(
            polygons: [
              Polygon(
                points: points,
                color: lineColor.withValues(alpha: 0.15),
                borderColor: lineColor,
                borderStrokeWidth: 2,
              ),
            ],
          ),
        if (!isPolygon && point != null)
          MarkerLayer(
            markers: [
              Marker(
                point: point,
                width: 20,
                height: 20,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.panel, width: 3),
                  ),
                ),
              ),
            ],
          ),
        if (isPolygon)
          MarkerLayer(
            markers: [
              for (var i = 0; i < points.length; i++)
                Marker(
                  key: ValueKey('point-$i'),
                  point: points[i],
                  width: 44,
                  height: 44,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onPointTap(i),
                    onLongPress: () => onPointLongPress(i),
                    child: Center(
                      child: _PointDot(
                        number: i + 1,
                        isSelected: i == selected,
                        color: lineColor,
                      ),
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

/// Titik sudut bernomor. Yang terpilih terisi penuh dan sedikit lebih besar.
class _PointDot extends StatelessWidget {
  const _PointDot({
    required this.number,
    required this.isSelected,
    required this.color,
  });

  final int number;
  final bool isSelected;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final size = isSelected ? 32.0 : 26.0;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isSelected ? color : AppColors.panel,
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 2),
      ),
      child: Text(
        '$number',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: isSelected ? AppColors.onAccent : color,
        ),
      ),
    );
  }
}
