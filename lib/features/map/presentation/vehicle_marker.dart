import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../vehicles/domain/vehicle.dart';
import '../../vehicles/presentation/status_pill.dart';
import '../../vehicles/presentation/vehicle_type_icon.dart';

/// Offline memakai abu-abu yang lebih gelap dari titik status di daftar,
/// supaya penanda tetap jelas di atas peta tanpa menyilaukan.
Color _markerColor(VehicleStatus status) =>
    status == VehicleStatus.offline ? AppColors.ink3 : status.color;

/// Penanda kendaraan di peta: lingkaran warna status dengan cincin putih,
/// datar tanpa bayangan. Yang terpilih lebih besar dan bercincin aksen.
class VehicleMarker extends StatelessWidget {
  const VehicleMarker({
    super.key,
    required this.vehicle,
    required this.isSelected,
    required this.onTap,
  });

  final Vehicle vehicle;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final size = isSelected ? 50.0 : 40.0;

    return Semantics(
      button: true,
      label: '${vehicle.name}, ${vehicle.status.label}',
      child: GestureDetector(
        onTap: onTap,
        child: Center(
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: _markerColor(vehicle.status),
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? AppColors.accent : AppColors.panel,
                width: 3,
              ),
            ),
            child: Icon(vehicle.type.icon,
                size: isSelected ? 24 : 20, color: AppColors.onAccent),
          ),
        ),
      ),
    );
  }
}
