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
  });

  /// Kosong untuk geofence yang belum disimpan
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final int radiusMeters;
  final GeofenceType type;
  final bool isActive;
  final List<String> vehicleIds;

  factory Geofence.fromJson(Map<String, dynamic> json) {
    final center = json['center'] as Map<String, dynamic>;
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
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'center': {'latitude': latitude, 'longitude': longitude},
        'radius_meters': radiusMeters,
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
      );
}

class GeofenceFailure implements Exception {
  const GeofenceFailure(this.message);

  final String message;
}
