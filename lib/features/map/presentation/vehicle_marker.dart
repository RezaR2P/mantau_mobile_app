import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../vehicles/domain/vehicle.dart';
import '../../vehicles/presentation/status_pill.dart';
import '../../vehicles/presentation/vehicle_type_icon.dart';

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
    return Semantics(
      button: true,
      label: '${vehicle.name}, ${vehicle.status.label}',
      child: GestureDetector(
        onTap: onTap,
        child: Center(
          child: Container(
            width: isSelected ? 48 : 38,
            height: isSelected ? 48 : 38,
            decoration: BoxDecoration(
              color: vehicle.status.color,
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? AppColors.brand500 : AppColors.surface,
                width: 3,
              ),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x400F172A),
                    blurRadius: 8,
                    offset: Offset(0, 2)),
              ],
            ),
            child: Icon(vehicle.type.icon,
                size: isSelected ? 22 : 18, color: AppColors.surface),
          ),
        ),
      ),
    );
  }
}
