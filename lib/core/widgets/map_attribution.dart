import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../theme/app_colors.dart';

/// Atribusi OpenFreeMap/OpenMapTiles/OpenStreetMap yang wajib ada di setiap peta.
/// Pengganti SimpleAttributionWidget yang sudah deprecated.
Widget mapAttribution({Alignment alignment = Alignment.bottomRight}) =>
    SimpleAttributionLayer(
      alignment: alignment,
      backgroundColor: AppColors.panel.withValues(alpha: 0.85),
      foregroundColor: AppColors.ink3,
      builder: (context) => const Text(
        'OpenFreeMap © OpenMapTiles Data from OpenStreetMap',
        style: TextStyle(fontSize: 10.5),
      ),
    );
