class DashboardStats {
  const DashboardStats({
    required this.totalVehicles,
    required this.activeVehicles,
    required this.idleVehicles,
    required this.offlineVehicles,
    required this.totalDevices,
    required this.onlineDevices,
    required this.distanceTodayKm,
  });

  final int totalVehicles;
  final int activeVehicles;
  final int idleVehicles;
  final int offlineVehicles;
  final int totalDevices;
  final int onlineDevices;
  final double distanceTodayKm;

  factory DashboardStats.fromJson(Map<String, dynamic> json) => DashboardStats(
        totalVehicles: (json['total_vehicles'] as num).toInt(),
        activeVehicles: (json['active_vehicles'] as num).toInt(),
        idleVehicles: (json['idle_vehicles'] as num).toInt(),
        offlineVehicles: (json['offline_vehicles'] as num).toInt(),
        totalDevices: (json['total_devices'] as num).toInt(),
        onlineDevices: (json['online_devices'] as num).toInt(),
        distanceTodayKm: (json['total_distance_today_km'] as num).toDouble(),
      );
}
