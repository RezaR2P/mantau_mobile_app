import 'package:flutter_test/flutter_test.dart';
import 'package:mantau/features/vehicles/domain/vehicle.dart';

void main() {
  test('membaca kendaraan yang belum punya lokasi', () {
    final vehicle = Vehicle.fromJson({
      'id': 'vhc_001',
      'name': 'Toyota Avanza',
      'plate_number': 'B 1234 XYZ',
      'type': 'car',
      'status': 'offline',
      'location': null,
    });

    expect(vehicle.status, VehicleStatus.offline);
    expect(vehicle.location, isNull);
  });
}
