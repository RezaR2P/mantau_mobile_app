import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/data/api_providers.dart';
import '../domain/trip.dart';

class HistoryRepository {
  const HistoryRepository(this._dio);

  final Dio _dio;

  /// [date] berformat YYYY-MM-DD, hari dihitung dalam WIB oleh server
  Future<TripHistory> fetch(String vehicleId, String date) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/vehicles/$vehicleId/trips',
      queryParameters: {'date': date},
    );
    return TripHistory.fromJson(
        response.data!['data'] as Map<String, dynamic>);
  }
}

final historyRepositoryProvider = Provider<HistoryRepository>(
  (ref) => HistoryRepository(ref.watch(authDioProvider)),
);
