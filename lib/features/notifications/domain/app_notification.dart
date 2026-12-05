enum NotificationType {
  geofenceEnter,
  geofenceExit,
  deviceOffline,
  other;

  static NotificationType fromApi(String value) => switch (value) {
        'geofence_enter' => geofenceEnter,
        'geofence_exit' => geofenceExit,
        'device_offline' => deviceOffline,
        _ => other,
      };
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.isRead,
    required this.createdAt,
    this.vehicleId,
  });

  final String id;
  final NotificationType type;
  final String title;
  final String message;
  final bool isRead;
  final DateTime createdAt;
  final String? vehicleId;

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: json['id'] as String,
        type: NotificationType.fromApi(json['type'] as String),
        title: json['title'] as String,
        message: json['message'] as String,
        isRead: json['is_read'] as bool,
        createdAt: DateTime.parse(json['created_at'] as String),
        vehicleId: json['vehicle_id'] as String?,
      );

  AppNotification copyWith({bool? isRead}) => AppNotification(
        id: id,
        type: type,
        title: title,
        message: message,
        isRead: isRead ?? this.isRead,
        createdAt: createdAt,
        vehicleId: vehicleId,
      );
}
