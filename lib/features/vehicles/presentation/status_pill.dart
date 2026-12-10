import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/status_dot.dart';
import '../domain/vehicle.dart';

extension VehicleStatusColor on VehicleStatus {
  Color get color => switch (this) {
        VehicleStatus.active => AppColors.moving,
        VehicleStatus.idle => AppColors.idle,
        VehicleStatus.offline => AppColors.offline,
        VehicleStatus.alert => AppColors.alert,
      };
}

/// Nama lama dipertahankan agar pemakai tidak berubah.
/// Tampilannya kini titik kecil + teks, bukan pill berwarna.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.status});

  final VehicleStatus status;

  @override
  Widget build(BuildContext context) =>
      StatusDot(color: status.color, label: status.label);
}
