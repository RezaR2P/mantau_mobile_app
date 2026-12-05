import 'package:flutter_test/flutter_test.dart';
import 'package:mantau/features/devices/domain/device.dart';
import 'package:mantau/features/vehicles/domain/vehicle.dart';

void main() {
  test('perangkat dibaca dari API', () {
    final json = {
      'id': 'dev_001',
      'serial_number': 'MNT-001',
      'status': 'online',
      'vehicle_id': 'vhc_001',
      'vehicle_name': 'Toyota Avanza',
      'vehicle_plate': 'B 1234 XYZ',
      'last_seen_at': '2026-12-05T07:51:06.000Z',
    };

    final device = Device.fromJson(json);
    expect(device.isOnline, isTrue);
    expect(device.lastSeenAt, isNotNull);

    final never = Device.fromJson(
        {...json, 'status': 'offline', 'last_seen_at': null});
    expect(never.isOnline, isFalse);
    expect(never.lastSeenAt, isNull);
  });

  test('kendaraan mengenali ada tidaknya perangkat', () {
    final json = {
      'id': 'vhc_002',
      'name': 'Vario',
      'plate_number': 'D 1 AA',
      'type': 'motorcycle',
      'status': 'offline',
      'location': null,
    };

    expect(Vehicle.fromJson({...json, 'device_id': null}).deviceId, isNull);
    expect(Vehicle.fromJson({...json, 'device_id': 'dev_001'}).deviceId,
        'dev_001');
  });
}
