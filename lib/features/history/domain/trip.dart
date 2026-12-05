class TripPoint {
  const TripPoint({
    required this.latitude,
    required this.longitude,
    required this.time,
    this.speedKmh,
  });

  final double latitude;
  final double longitude;
  final DateTime time;
  final double? speedKmh;

  factory TripPoint.fromJson(Map<String, dynamic> json) => TripPoint(
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        time: DateTime.parse(json['timestamp'] as String),
        speedKmh: (json['speed_kmh'] as num?)?.toDouble(),
      );
}

class Trip {
  const Trip({
    required this.id,
    required this.startTime,
    required this.endTime,
    required this.distanceKm,
    required this.durationMinutes,
    required this.maxSpeedKmh,
    required this.avgSpeedKmh,
    required this.points,
  });

  final String id;
  final DateTime startTime;
  final DateTime endTime;
  final double distanceKm;
  final int durationMinutes;
  final double maxSpeedKmh;
  final double avgSpeedKmh;
  final List<TripPoint> points;

  factory Trip.fromJson(Map<String, dynamic> json) => Trip(
        id: json['id'] as String,
        startTime: DateTime.parse(json['start_time'] as String),
        endTime: DateTime.parse(json['end_time'] as String),
        distanceKm: (json['distance_km'] as num).toDouble(),
        durationMinutes: (json['duration_minutes'] as num).toInt(),
        maxSpeedKmh: (json['max_speed_kmh'] as num).toDouble(),
        avgSpeedKmh: (json['avg_speed_kmh'] as num).toDouble(),
        points: [
          for (final point in json['route_points'] as List<dynamic>)
            TripPoint.fromJson(point as Map<String, dynamic>),
        ],
      );
}

class TripHistory {
  const TripHistory({
    required this.totalDistanceKm,
    required this.totalDurationMinutes,
    required this.maxSpeedKmh,
    required this.trips,
  });

  final double totalDistanceKm;
  final int totalDurationMinutes;
  final double maxSpeedKmh;
  final List<Trip> trips;

  factory TripHistory.fromJson(Map<String, dynamic> json) {
    final summary = json['summary'] as Map<String, dynamic>;
    return TripHistory(
      totalDistanceKm: (summary['total_distance_km'] as num).toDouble(),
      totalDurationMinutes: (summary['total_duration_minutes'] as num).toInt(),
      maxSpeedKmh: (summary['max_speed_kmh'] as num).toDouble(),
      trips: [
        for (final trip in json['trips'] as List<dynamic>)
          Trip.fromJson(trip as Map<String, dynamic>),
      ],
    );
  }
}
