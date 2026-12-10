import 'package:flutter/widgets.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../domain/vehicle.dart';

extension VehicleTypeIcon on VehicleType {
  IconData get icon => switch (this) {
        VehicleType.car => PhosphorIconsRegular.car,
        VehicleType.motorcycle => PhosphorIconsRegular.motorcycle,
        VehicleType.truck => PhosphorIconsRegular.truck,
        VehicleType.bus => PhosphorIconsRegular.bus,
        VehicleType.other => PhosphorIconsRegular.carSimple,
      };
}
