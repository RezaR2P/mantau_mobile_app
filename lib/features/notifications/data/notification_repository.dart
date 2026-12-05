import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/data/api_providers.dart';
import '../domain/app_notification.dart';

class NotificationPage {
  const NotificationPage({
    required this.items,
    required this.page,
    required this.totalPages,
    required this.total,
  });

  final List<AppNotification> items;
  final int page;
  final int totalPages;
  final int total;
}

class NotificationRepository {
  const NotificationRepository(this._dio);

  final Dio _dio;

  Future<NotificationPage> fetch({
    bool unreadOnly = false,
    int page = 1,
    int limit = 20,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/notifications',
      queryParameters: {
        'page': page,
        'limit': limit,
        if (unreadOnly) 'read': 'false',
      },
    );
    final data = response.data!['data'] as Map<String, dynamic>;
    final pagination = data['pagination'] as Map<String, dynamic>;

    return NotificationPage(
      items: [
        for (final item in data['notifications'] as List<dynamic>)
          AppNotification.fromJson(item as Map<String, dynamic>),
      ],
      page: (pagination['page'] as num).toInt(),
      totalPages: (pagination['total_pages'] as num).toInt(),
      total: (pagination['total'] as num).toInt(),
    );
  }

  /// Hanya butuh jumlahnya, jadi satu item per halaman sudah cukup
  Future<int> unreadCount() async =>
      (await fetch(unreadOnly: true, limit: 1)).total;

  Future<void> markRead(String id) =>
      _dio.put<void>('/notifications/$id/read');

  Future<void> markAllRead() => _dio.put<void>('/notifications/read-all');
}

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => NotificationRepository(ref.watch(authDioProvider)),
);
