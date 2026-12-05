class Device {
  const Device({
    required this.id,
    required this.serialNumber,
    required this.isOnline,
    required this.vehicleId,
    required this.vehicleName,
    required this.vehiclePlate,
    this.lastSeenAt,
  });

  final String id;
  final String serialNumber;
  final bool isOnline;
  final String vehicleId;
  final String vehicleName;
  final String vehiclePlate;
  final DateTime? lastSeenAt;

  factory Device.fromJson(Map<String, dynamic> json) => Device(
        id: json['id'] as String,
        serialNumber: json['serial_number'] as String,
        isOnline: json['status'] == 'online',
        vehicleId: json['vehicle_id'] as String,
        vehicleName: json['vehicle_name'] as String,
        vehiclePlate: json['vehicle_plate'] as String,
        lastSeenAt: json['last_seen_at'] == null
            ? null
            : DateTime.parse(json['last_seen_at'] as String),
      );
}

class DeviceFailure implements Exception {
  const DeviceFailure(this.message);

  final String message;
}
