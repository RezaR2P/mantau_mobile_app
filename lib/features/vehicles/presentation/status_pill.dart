import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../domain/vehicle.dart';

extension VehicleStatusColor on VehicleStatus {
  Color get color => switch (this) {
        VehicleStatus.active => AppColors.statusMoving,
        VehicleStatus.idle => AppColors.statusIdle,
        VehicleStatus.offline => AppColors.statusOffline,
        VehicleStatus.alert => AppColors.statusAlert,
      };
}

class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.status});

  final VehicleStatus status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: status.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 8, color: status.color),
          const SizedBox(width: AppSpacing.xs),
          // Teks gelap agar tetap terbaca di atas latar bertint
          Text(
            status.label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textBody,
            ),
          ),
        ],
      ),
    );
  }
}
