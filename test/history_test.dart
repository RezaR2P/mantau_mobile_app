import 'package:flutter_test/flutter_test.dart';
import 'package:mantau/features/history/domain/trip.dart';
import 'package:mantau/features/history/presentation/history_format.dart';

void main() {
  test('membaca respons /vehicles/:id/trips', () {
    final history = TripHistory.fromJson({
      'summary': {
        'total_distance_km': 2,
        'total_duration_minutes': 10,
        'max_speed_kmh': 40,
        'total_trips': 1,
      },
      'trips': [
        {
          'id': 'trip_001',
          'start_time': '2026-12-05T01:00:00.000Z',
          'end_time': '2026-12-05T01:10:00.000Z',
          'distance_km': 2.0,
          'duration_minutes': 10,
          'max_speed_kmh': 40.0,
          'avg_speed_kmh': 12.5,
          'route_points': [
            {
              'latitude': -6.2,
              'longitude': 106.8,
              'speed_kmh': null,
              'timestamp': '2026-12-05T01:00:00.000Z',
            },
          ],
        },
      ],
    });

    expect(history.trips.single.id, 'trip_001');
    expect(history.trips.single.points.single.speedKmh, isNull);
    expect(history.totalDistanceKm, 2.0);
  });

  test('hari ini mengikuti WIB, bukan zona perangkat', () {
    // 17.30 UTC sudah hari berikutnya di WIB
    final today = wibToday(DateTime.utc(2026, 12, 5, 17, 30));
    expect(toApiDate(today), '2026-12-06');
    expect(toApiDate(wibToday(DateTime.utc(2026, 12, 5, 16, 59))), '2026-12-05');
  });

  test('format tanggal, jam, dan durasi', () {
    expect(formatDate(DateTime.utc(2026, 12, 5)), 'Sabtu, 5 Des 2026');
    expect(formatClock(DateTime.utc(2026, 12, 5, 1, 5)), '08.05');
    expect(formatDuration(45), '45 mnt');
    expect(formatDuration(83), '1 j 23 mnt');
    expect(formatDuration(120), '2 j');
  });
}
