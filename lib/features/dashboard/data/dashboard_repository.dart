import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/data/api_providers.dart';
import '../domain/dashboard_stats.dart';

class DashboardRepository {
  const DashboardRepository(this._dio);

  final Dio _dio;

  Future<DashboardStats> fetchStats() async {
    final response =
        await _dio.get<Map<String, dynamic>>('/dashboard/stats');
    return DashboardStats.fromJson(
        response.data!['data'] as Map<String, dynamic>);
  }
}

final dashboardRepositoryProvider = Provider<DashboardRepository>(
  (ref) => DashboardRepository(ref.watch(authDioProvider)),
);
