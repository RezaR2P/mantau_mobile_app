import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../domain/vehicle.dart';

extension VehicleTypeIcon on VehicleType {
  IconData get icon => switch (this) {
        VehicleType.car => LucideIcons.car,
        VehicleType.motorcycle => LucideIcons.bike,
        VehicleType.truck => LucideIcons.truck,
        VehicleType.bus => LucideIcons.bus,
        VehicleType.other => LucideIcons.carFront,
      };
}
