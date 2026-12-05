import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/data/api_providers.dart';
import '../domain/vehicle.dart';

class VehiclePage {
  const VehiclePage({
    required this.vehicles,
    required this.page,
    required this.totalPages,
    required this.total,
  });

  final List<Vehicle> vehicles;
  final int page;
  final int totalPages;
  final int total;
}

class VehicleFailure implements Exception {
  const VehicleFailure(this.message);

  final String message;
}

class VehicleRepository {
  const VehicleRepository(this._dio);

  final Dio _dio;

  Future<Vehicle> create({
    required String name,
    required String plateNumber,
    required VehicleType type,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>('/vehicles', data: {
        'name': name,
        'plate_number': plateNumber,
        'type': type.name,
      });
      return Vehicle.fromJson(response.data!['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map && data['message'] is String) {
        throw VehicleFailure(data['message'] as String);
      }
      throw const VehicleFailure(
          'Tidak dapat terhubung ke server. Periksa koneksi Anda.');
    }
  }

  Future<Vehicle> fetchById(String id) async {
    final response = await _dio.get<Map<String, dynamic>>('/vehicles/$id');
    return Vehicle.fromJson(response.data!['data'] as Map<String, dynamic>);
  }

  Future<VehiclePage> fetch({
    VehicleStatus? status,
    String search = '',
    int page = 1,
    int limit = 20,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/vehicles',
      queryParameters: {
        'page': page,
        'limit': limit,
        if (status != null) 'status': status.name,
        if (search.isNotEmpty) 'search': search,
      },
    );

    final data = response.data!['data'] as Map<String, dynamic>;
    final pagination = data['pagination'] as Map<String, dynamic>;

    return VehiclePage(
      vehicles: (data['vehicles'] as List)
          .map((item) => Vehicle.fromJson(item as Map<String, dynamic>))
          .toList(),
      page: pagination['page'] as int,
      totalPages: pagination['total_pages'] as int,
      total: pagination['total'] as int,
    );
  }
}

final vehicleRepositoryProvider = Provider<VehicleRepository>(
  (ref) => VehicleRepository(ref.watch(authDioProvider)),
);
