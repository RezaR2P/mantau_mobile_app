import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/labeled_text_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../../dashboard/presentation/dashboard_screen.dart';
import '../../vehicles/presentation/all_vehicles_provider.dart';
import '../../vehicles/presentation/vehicle_list_controller.dart';
import '../data/device_repository.dart';
import '../domain/claim_code.dart';
import '../domain/device.dart';
import 'claim_scanner_screen.dart';
import 'device_list_screen.dart';

class DeviceFormScreen extends ConsumerStatefulWidget {
  const DeviceFormScreen({super.key});

  @override
  ConsumerState<DeviceFormScreen> createState() => _DeviceFormScreenState();
}

class _DeviceFormScreenState extends ConsumerState<DeviceFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _serial = TextEditingController();
  final _key = TextEditingController();
  String? _vehicleId;
  bool _hideKey = true;
  bool _showVehicleError = false;
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _serial.dispose();
    _key.dispose();
    super.dispose();
  }

  /// Kamera hanya ada di HP; di desktop tombol pindai disembunyikan
  bool get _canScan =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> _scan() async {
    final code = await Navigator.of(context).push<ClaimCode>(
      MaterialPageRoute(builder: (_) => const ClaimScannerScreen()),
    );
    if (code == null || !mounted) return;

    setState(() {
      _serial.text = code.serial;
      _key.text = code.key;
      _hideKey = true;
      _error = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Kode ${code.serial} terbaca. Pilih kendaraan lalu '
            'pasang perangkat.'),
      ),
    );
  }

  Future<void> _save() async {
    if (_isSaving) return;
    final valid = _formKey.currentState!.validate();
    setState(() => _showVehicleError = _vehicleId == null);
    final vehicleId = _vehicleId;
    if (!valid || vehicleId == null) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      await ref.read(deviceRepositoryProvider).add(
            serialNumber: _serial.text.trim(),
            deviceKey: _key.text,
            vehicleId: vehicleId,
          );
      ref.invalidate(deviceListProvider);
      ref.invalidate(allVehiclesProvider);
      ref.invalidate(vehicleListProvider);
      ref.invalidate(dashboardStatsProvider);
      if (mounted) context.pop();
    } on DeviceFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      debugPrint('Gagal menambah perangkat: $e');
      if (mounted) setState(() => _error = 'Terjadi kesalahan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final vehicles = ref.watch(allVehiclesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Tambah Perangkat')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              if (_canScan) ...[
                OutlinedButton.icon(
                  onPressed: _isSaving ? null : _scan,
                  icon: const Icon(PhosphorIconsRegular.qrCode),
                  label: const Text('Pindai QR'),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Text(
                    'Atau isi manual di bawah ini.',
                    textAlign: TextAlign.center,
                    style: text.labelMedium,
                  ),
                ),
              ],
              LabeledTextField(
                label: 'Nomor seri',
                hint: 'Contoh: MNT-001',
                controller: _serial,
                enabled: !_isSaving,
                textInputAction: TextInputAction.next,
                validator: (value) => (value?.trim().isEmpty ?? true)
                    ? 'Nomor seri wajib diisi'
                    : null,
              ),
              const SizedBox(height: AppSpacing.md),
              LabeledTextField(
                label: 'Kunci perangkat',
                controller: _key,
                enabled: !_isSaving,
                obscureText: _hideKey,
                textInputAction: TextInputAction.done,
                validator: (value) => (value == null || value.isEmpty)
                    ? 'Kunci perangkat wajib diisi'
                    : null,
                suffixIcon: IconButton(
                  tooltip: _hideKey ? 'Tampilkan kunci' : 'Sembunyikan kunci',
                  icon: Icon(_hideKey ? LucideIcons.eye : LucideIcons.eyeOff),
                  onPressed: () => setState(() => _hideKey = !_hideKey),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(
                  'Kunci yang sama dengan DEVICE_KEY di firmware perangkat.',
                  style: text.labelMedium,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Pasang ke kendaraan', style: text.labelMedium),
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
                data: (items) {
                  final free =
                      items.where((vehicle) => vehicle.deviceId == null).toList();
                  if (free.isEmpty) {
                    return Padding(
                      padding:
                          const EdgeInsets.symmetric(vertical: AppSpacing.md),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text('Tidak ada kendaraan tanpa perangkat.'),
                          ),
                          TextButton(
                            onPressed: () => context.push('/add-vehicle'),
                            child: const Text('Tambah kendaraan'),
                          ),
                        ],
                      ),
                    );
                  }
                  return IgnorePointer(
                    ignoring: _isSaving,
                    child: RadioGroup<String>(
                      groupValue: _vehicleId,
                      onChanged: (value) => setState(() {
                        _vehicleId = value;
                        _showVehicleError = false;
                      }),
                      child: Column(
                        children: [
                          for (final vehicle in free)
                            RadioListTile<String>(
                              contentPadding: EdgeInsets.zero,
                              value: vehicle.id,
                              title: Text(vehicle.name),
                              subtitle: Text(vehicle.plateNumber),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              if (_showVehicleError)
                Text('Pilih kendaraan',
                    style: text.labelMedium
                        ?.copyWith(color: AppColors.statusAlert)),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(_error!,
                    style: text.bodyMedium
                        ?.copyWith(color: AppColors.statusAlert)),
              ],
              const SizedBox(height: AppSpacing.lg),
              PrimaryButton(
                label: 'Pasang perangkat',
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
