import 'package:flutter_test/flutter_test.dart';
import 'package:mantau/features/geofence/domain/geofence.dart';
import 'package:mantau/features/notifications/domain/app_notification.dart';

void main() {
  test('membaca notifikasi dan mengenali jenis yang tidak dikenal', () {
    final json = {
      'id': 'notif_001',
      'type': 'geofence_exit',
      'title': 'Keluar Area',
      'message': 'B 1234 XYZ keluar dari Area Kantor',
      'vehicle_id': 'vhc_001',
      'is_read': false,
      'data': {},
      'created_at': '2026-12-05T07:51:06.000Z',
    };

    final item = AppNotification.fromJson(json);
    expect(item.type, NotificationType.geofenceExit);
    expect(item.isRead, isFalse);
    expect(item.copyWith(isRead: true).isRead, isTrue);

    final unknown = AppNotification.fromJson({
      ...json,
      'type': 'jenis_baru',
      'vehicle_id': null,
    });
    expect(unknown.type, NotificationType.other);
    expect(unknown.vehicleId, isNull);
  });

  test('geofence dibaca dari API dan dikirim dalam bentuk yang sama', () {
    final geofence = Geofence.fromJson({
      'id': 'geo_001',
      'name': 'Kantor',
      'center': {'latitude': -6.2, 'longitude': 106.8},
      'radius_meters': 500,
      'type': 'exit',
      'is_active': true,
      'vehicle_ids': ['vhc_001'],
      'created_at': '2026-12-05T07:51:06.000Z',
    });

    expect(geofence.type, GeofenceType.exit);
    expect(geofence.shape, GeofenceShape.circle);
    expect(geofence.polygon, isEmpty);
    expect(geofence.toJson(), {
      'name': 'Kantor',
      'shape': 'circle',
      'center': {'latitude': -6.2, 'longitude': 106.8},
      'radius_meters': 500,
      'type': 'exit',
      'is_active': true,
      'vehicle_ids': ['vhc_001'],
    });
    expect(geofence.copyWith(isActive: false).isActive, isFalse);
  });
}
