import 'package:latlong2/latlong.dart';

enum GeofenceType {
  enter('enter', 'Masuk'),
  exit('exit', 'Keluar'),
  both('both', 'Keduanya');

  const GeofenceType(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static GeofenceType fromApi(String value) =>
      values.firstWhere((type) => type.apiValue == value, orElse: () => both);
}

enum GeofenceShape {
  circle('circle', 'Lingkaran'),
  polygon('polygon', 'Gambar area');

  const GeofenceShape(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static GeofenceShape fromApi(String? value) => values.firstWhere(
        (shape) => shape.apiValue == value,
        orElse: () => circle,
      );
}

class Geofence {
  const Geofence({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
    required this.type,
    required this.isActive,
    required this.vehicleIds,
    this.shape = GeofenceShape.circle,
    this.polygon = const [],
  });

  /// Kosong untuk geofence yang belum disimpan
  final String id;
  final String name;

  /// Pusat lingkaran. Untuk poligon, titik berat yang dihitung server.
  final double latitude;
  final double longitude;

  /// Jari-jari lingkaran. Untuk poligon, jari-jari pembatas dari server.
  final int radiusMeters;
  final GeofenceType type;
  final bool isActive;
  final List<String> vehicleIds;
  final GeofenceShape shape;

  /// Titik sudut area, hanya terisi saat [shape] poligon
  final List<LatLng> polygon;

  bool get isPolygon => shape == GeofenceShape.polygon && polygon.length >= 3;

  factory Geofence.fromJson(Map<String, dynamic> json) {
    final center = json['center'] as Map<String, dynamic>;
    final rawPolygon = json['polygon'] as List<dynamic>?;

    return Geofence(
      id: json['id'] as String,
      name: json['name'] as String,
      latitude: (center['latitude'] as num).toDouble(),
      longitude: (center['longitude'] as num).toDouble(),
      radiusMeters: (json['radius_meters'] as num).toInt(),
      type: GeofenceType.fromApi(json['type'] as String),
      isActive: json['is_active'] as bool,
      vehicleIds: [
        for (final id in json['vehicle_ids'] as List<dynamic>) id as String,
      ],
      // Server lama tidak mengirim shape; anggap lingkaran
      shape: GeofenceShape.fromApi(json['shape'] as String?),
      polygon: [
        for (final item in rawPolygon ?? const <dynamic>[])
          LatLng(
            ((item as Map<String, dynamic>)['latitude'] as num).toDouble(),
            (item['longitude'] as num).toDouble(),
          ),
      ],
    );
  }

  /// Poligon dikirim tanpa pusat dan radius: server menghitungnya sendiri
  Map<String, dynamic> toJson() => {
        'name': name,
        'shape': shape.apiValue,
        if (shape == GeofenceShape.polygon)
          'polygon': [
            for (final point in polygon)
              {'latitude': point.latitude, 'longitude': point.longitude},
          ]
        else ...{
          'center': {'latitude': latitude, 'longitude': longitude},
          'radius_meters': radiusMeters,
        },
        'type': type.apiValue,
        'is_active': isActive,
        'vehicle_ids': vehicleIds,
      };

  Geofence copyWith({bool? isActive}) => Geofence(
        id: id,
        name: name,
        latitude: latitude,
        longitude: longitude,
        radiusMeters: radiusMeters,
        type: type,
        isActive: isActive ?? this.isActive,
        vehicleIds: vehicleIds,
        shape: shape,
        polygon: polygon,
      );
}

class GeofenceFailure implements Exception {
  const GeofenceFailure(this.message);

  final String message;
}
