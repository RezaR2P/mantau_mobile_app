import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/data/api_providers.dart';
import '../domain/geofence.dart';

class GeofenceRepository {
  const GeofenceRepository(this._dio);

  final Dio _dio;

  Future<List<Geofence>> fetchAll() => _guard(() async {
        final response = await _dio.get<Map<String, dynamic>>('/geofences');
        final data = response.data!['data'] as Map<String, dynamic>;
        return [
          for (final item in data['geofences'] as List<dynamic>)
            Geofence.fromJson(item as Map<String, dynamic>),
        ];
      });

  Future<void> create(Geofence geofence) =>
      _guard(() => _dio.post<void>('/geofences', data: geofence.toJson()));

  Future<void> update(Geofence geofence) => _guard(
      () => _dio.put<void>('/geofences/${geofence.id}', data: geofence.toJson()));

  Future<void> delete(String id) =>
      _guard(() => _dio.delete<void>('/geofences/$id'));

  /// Mengubah error jaringan menjadi pesan yang bisa langsung ditampilkan
  Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map && data['message'] is String) {
        throw GeofenceFailure(data['message'] as String);
      }
      throw const GeofenceFailure(
          'Tidak dapat terhubung ke server. Periksa koneksi Anda.');
    }
  }
}

final geofenceRepositoryProvider = Provider<GeofenceRepository>(
  (ref) => GeofenceRepository(ref.watch(authDioProvider)),
);
