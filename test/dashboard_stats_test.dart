import 'package:flutter_test/flutter_test.dart';
import 'package:mantau/features/dashboard/domain/dashboard_stats.dart';

void main() {
  test('membaca respons /dashboard/stats', () {
    final stats = DashboardStats.fromJson({
      'total_vehicles': 5,
      'active_vehicles': 1,
      'idle_vehicles': 1,
      'offline_vehicles': 3,
      'alert_count': 0,
      'unread_notifications': 0,
      'total_distance_today_km': 2, // bilangan bulat tetap diterima
      'total_devices': 4,
      'online_devices': 2,
    });

    expect(stats.totalVehicles, 5);
    expect(stats.onlineDevices, 2);
    expect(stats.distanceTodayKm, 2.0);
  });
}
