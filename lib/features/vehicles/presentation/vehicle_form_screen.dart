import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/labeled_text_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../../dashboard/presentation/dashboard_screen.dart';
import '../data/vehicle_repository.dart';
import '../domain/vehicle.dart';
import 'all_vehicles_provider.dart';
import 'vehicle_list_controller.dart';
import 'vehicle_type_icon.dart';

class VehicleFormScreen extends ConsumerStatefulWidget {
  const VehicleFormScreen({super.key});

  @override
  ConsumerState<VehicleFormScreen> createState() => _VehicleFormScreenState();
}

class _VehicleFormScreenState extends ConsumerState<VehicleFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _plate = TextEditingController();
  VehicleType _type = VehicleType.car;
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _plate.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Nama wajib diisi';
    if (name.length > 100) return 'Nama maksimal 100 karakter';
    return null;
  }

  String? _validatePlate(String? value) {
    final plate = value?.trim() ?? '';
    if (plate.isEmpty) return 'Plat nomor wajib diisi';
    if (plate.length > 20) return 'Plat nomor maksimal 20 karakter';
    return null;
  }

  Future<void> _save() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      await ref.read(vehicleRepositoryProvider).create(
            name: _name.text.trim(),
            plateNumber: _plate.text.trim(),
            type: _type,
          );
      // Daftar, pilihan, dan ringkasan harus memuat kendaraan baru
      ref.invalidate(vehicleListProvider);
      ref.invalidate(allVehiclesProvider);
      ref.invalidate(dashboardStatsProvider);
      if (mounted) context.pop();
    } on VehicleFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      debugPrint('Gagal menambah kendaraan: $e');
      if (mounted) setState(() => _error = 'Terjadi kesalahan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Tambah Kendaraan')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              LabeledTextField(
                label: 'Nama',
                hint: 'Contoh: Toyota Avanza',
                controller: _name,
                enabled: !_isSaving,
                textInputAction: TextInputAction.next,
                validator: _validateName,
              ),
              const SizedBox(height: AppSpacing.md),
              LabeledTextField(
                label: 'Plat nomor',
                hint: 'B 1234 XYZ',
                controller: _plate,
                enabled: !_isSaving,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _save(),
                validator: _validatePlate,
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Tipe', style: text.labelMedium),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final type in VehicleType.values)
                    ChoiceChip(
                      avatar: Icon(type.icon, size: 18),
                      label: Text(type.label),
                      selected: _type == type,
                      showCheckmark: false,
                      onSelected:
                          _isSaving ? null : (_) => setState(() => _type = type),
                    ),
                ],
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
