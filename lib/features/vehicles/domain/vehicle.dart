enum VehicleStatus {
  active('Bergerak'),
  idle('Diam'),
  offline('Offline'),
  alert('Alert');

  const VehicleStatus(this.label);
  final String label;
}

enum VehicleType {
  car('Mobil'),
  motorcycle('Motor'),
  truck('Truk'),
  bus('Bus'),
  other('Lainnya');

  const VehicleType(this.label);
  final String label;
}

class VehicleLocation {
  const VehicleLocation({
    required this.latitude,
    required this.longitude,
    required this.updatedAt,
    this.address,
    this.heading,
    this.speedKmh,
  });

  final double latitude;
  final double longitude;
  final DateTime updatedAt;
  final String? address;
  final double? heading;
  final double? speedKmh;

  factory VehicleLocation.fromJson(Map<String, dynamic> json) =>
      VehicleLocation(
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        updatedAt: DateTime.parse(json['updated_at'] as String),
        address: json['address'] as String?,
        heading: (json['heading'] as num?)?.toDouble(),
        speedKmh: (json['speed_kmh'] as num?)?.toDouble(),
      );
}

class Vehicle {
  const Vehicle({
    required this.id,
    required this.name,
    required this.plateNumber,
    required this.type,
    required this.status,
    this.location,
    this.deviceId,
  });

  final String id;
  final String name;
  final String plateNumber;
  final VehicleType type;
  final VehicleStatus status;
  final VehicleLocation? location;

  /// Kosong jika kendaraan belum memiliki perangkat
  final String? deviceId;

  factory Vehicle.fromJson(Map<String, dynamic> json) {
    final location = json['location'] as Map<String, dynamic>?;
    return Vehicle(
      id: json['id'] as String,
      name: json['name'] as String,
      plateNumber: json['plate_number'] as String,
      type: VehicleType.values.byName(json['type'] as String),
      status: VehicleStatus.values.byName(json['status'] as String),
      location: location == null ? null : VehicleLocation.fromJson(location),
      deviceId: json['device_id'] as String?,
    );
  }
}
