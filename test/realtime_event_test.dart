import 'package:flutter_test/flutter_test.dart';
import 'package:mantau/core/realtime/realtime_event.dart';
import 'package:mantau/core/realtime/sse_parser.dart';
import 'package:mantau/features/vehicles/domain/vehicle.dart';

const _vehicle = '''
{"vehicle":{"id":"vhc_001","name":"Avanza","plate_number":"B 1 ABC","type":"car",
"device_id":"dev_001","status":"active","location":{"latitude":-6.9,"longitude":107.6,
"address":null,"heading":90,"speed_kmh":40,"updated_at":"2026-12-11T03:25:29.000Z"},"stats":null}}''';

const _notification = '''
{"notification":{"id":"notif_001","type":"geofence_exit","title":"Keluar Area",
"message":"B 1 ABC keluar dari Rumah","vehicle_id":"vhc_001","is_read":false,
"data":{},"created_at":"2026-12-11T03:25:29.000Z"},"unread_count":4}''';

SseMessage message(String event, String data) =>
    SseMessage(event: event, data: data.replaceAll('\n', ''));

void main() {
  test('ready membawa interval detak jantung', () {
    final event = parseRealtimeEvent(message('ready', '{"heartbeat_seconds":25}'));

    expect(event, isA<RealtimeReady>());
    expect((event as RealtimeReady).heartbeatSeconds, 25);
  });

  test('vehicle.updated menjadi Vehicle', () {
    final event = parseRealtimeEvent(message('vehicle.updated', _vehicle));

    expect(event, isA<VehicleUpdated>());
    final vehicle = (event as VehicleUpdated).vehicle;
    expect(vehicle.id, 'vhc_001');
    expect(vehicle.status, VehicleStatus.active);
    expect(vehicle.location?.speedKmh, 40);
  });

  test('notification.created membawa jumlah belum dibaca', () {
    final event =
        parseRealtimeEvent(message('notification.created', _notification));

    expect(event, isA<NotificationCreated>());
    final created = event as NotificationCreated;
    expect(created.notification.id, 'notif_001');
    expect(created.notification.isRead, isFalse);
    expect(created.unreadCount, 4);
  });

  test('expired dan shutdown dikenali meski datanya kosong objek', () {
    expect(parseRealtimeEvent(message('expired', '{}')), isA<RealtimeExpired>());
    expect(parseRealtimeEvent(message('shutdown', '{}')), isA<RealtimeShutdown>());
  });

  test('event tidak dikenal dan data rusak menghasilkan null', () {
    expect(parseRealtimeEvent(message('lain', '{}')), isNull);
    expect(parseRealtimeEvent(message('vehicle.updated', 'bukan json')), isNull);
    expect(parseRealtimeEvent(message('vehicle.updated', '{"vehicle":{}}')), isNull);
  });
}
