import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_colors.dart';
import '../domain/geofence.dart';

/// Lapisan zona geofence untuk dipasang di FlutterMap.
/// Letakkan sebelum MarkerLayer supaya kendaraan tetap di atas zona.
/// Zona nonaktif digambar abu-abu dan lebih samar.
List<Widget> geofenceLayers(List<Geofence> geofences) {
  final polygons = <Polygon>[];
  final circles = <CircleMarker>[];

  for (final geofence in geofences) {
    final stroke = geofence.isActive ? AppColors.accent : AppColors.offline;
    final fill = stroke.withValues(alpha: geofence.isActive ? 0.12 : 0.06);

    if (geofence.isPolygon) {
      polygons.add(Polygon(
        points: geofence.polygon,
        color: fill,
        borderColor: stroke,
        borderStrokeWidth: 1.5,
      ));
    } else {
      circles.add(CircleMarker(
        point: LatLng(geofence.latitude, geofence.longitude),
        radius: geofence.radiusMeters.toDouble(),
        useRadiusInMeter: true,
        color: fill,
        borderColor: stroke,
        borderStrokeWidth: 1.5,
      ));
    }
  }

  return [
    if (polygons.isNotEmpty) PolygonLayer(polygons: polygons),
    if (circles.isNotEmpty) CircleLayer(circles: circles),
  ];
}
