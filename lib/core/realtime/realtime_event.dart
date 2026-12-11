import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../features/notifications/domain/app_notification.dart';
import '../../features/vehicles/domain/vehicle.dart';
import 'sse_parser.dart';

/// Kejadian dari `GET /v1/stream`.
sealed class RealtimeEvent {
  const RealtimeEvent();
}

class RealtimeReady extends RealtimeEvent {
  const RealtimeReady({required this.heartbeatSeconds});

  final int heartbeatSeconds;
}

class VehicleUpdated extends RealtimeEvent {
  const VehicleUpdated(this.vehicle);

  final Vehicle vehicle;
}

class NotificationCreated extends RealtimeEvent {
  const NotificationCreated(this.notification, {required this.unreadCount});

  final AppNotification notification;
  final int unreadCount;
}

/// Token atau sesi habis; klien harus menyambung ulang dengan token baru
class RealtimeExpired extends RealtimeEvent {
  const RealtimeExpired();
}

/// Server dimatikan (deploy); klien menyambung ulang
class RealtimeShutdown extends RealtimeEvent {
  const RealtimeShutdown();
}

/// Mengembalikan null untuk event yang tidak dikenal atau isinya rusak,
/// supaya satu bingkai buruk tidak menjatuhkan seluruh koneksi.
RealtimeEvent? parseRealtimeEvent(SseMessage message) {
  try {
    final json = message.data.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(message.data) as Map<String, dynamic>;

    return switch (message.event) {
      'ready' => RealtimeReady(
          heartbeatSeconds: (json['heartbeat_seconds'] as num?)?.toInt() ?? 25,
        ),
      'vehicle.updated' => VehicleUpdated(
          Vehicle.fromJson(json['vehicle'] as Map<String, dynamic>),
        ),
      'notification.created' => NotificationCreated(
          AppNotification.fromJson(
              json['notification'] as Map<String, dynamic>),
          unreadCount: (json['unread_count'] as num?)?.toInt() ?? 0,
        ),
      'expired' => const RealtimeExpired(),
      'shutdown' => const RealtimeShutdown(),
      _ => null,
    };
  } catch (e) {
    debugPrint('Bingkai realtime diabaikan (${message.event}): $e');
    return null;
  }
}
