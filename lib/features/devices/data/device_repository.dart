import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/data/api_providers.dart';
import '../domain/device.dart';

class DeviceRepository {
  const DeviceRepository(this._dio);

  final Dio _dio;

  Future<List<Device>> fetchAll() => _guard(() async {
        final response = await _dio.get<Map<String, dynamic>>('/devices');
        final data = response.data!['data'] as Map<String, dynamic>;
        return [
          for (final item in data['devices'] as List<dynamic>)
            Device.fromJson(item as Map<String, dynamic>),
        ];
      });

  Future<void> add({
    required String serialNumber,
    required String deviceKey,
    required String vehicleId,
  }) =>
      _guard(() => _dio.post<void>('/devices', data: {
            'serial_number': serialNumber,
            'device_key': deviceKey,
            'vehicle_id': vehicleId,
          }));

  Future<void> move(String deviceId, String vehicleId) => _guard(
      () => _dio.put<void>('/devices/$deviceId', data: {'vehicle_id': vehicleId}));

  /// Mengubah error jaringan menjadi pesan yang bisa langsung ditampilkan
  Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map && data['message'] is String) {
        throw DeviceFailure(data['message'] as String);
      }
      throw const DeviceFailure(
          'Tidak dapat terhubung ke server. Periksa koneksi Anda.');
    }
  }
}

final deviceRepositoryProvider = Provider<DeviceRepository>(
  (ref) => DeviceRepository(ref.watch(authDioProvider)),
);
