import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../domain/auth_failure.dart';
import '../domain/user.dart';
import 'api_providers.dart';
import 'session_storage.dart';

class AuthRepository {
  const AuthRepository(this._dio, this._authDio, this._storage);

  final Dio _dio;
  final Dio _authDio;
  final SessionStorage _storage;

  Future<User?> restore() async => (await _storage.read())?.user;

  Future<User> login(String email, String password) => _authenticate(
        '/auth/login',
        {'email': email, 'password': password},
      );

  Future<User> register(String name, String email, String password) =>
      _authenticate(
        '/auth/register',
        {'name': name, 'email': email, 'password': password},
      );

  /// Login dan register membalas dengan bentuk yang sama: user dan token
  Future<User> _authenticate(String path, Map<String, String> body) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(path, data: body);
      final session =
          Session.fromApi(response.data!['data'] as Map<String, dynamic>);
      await _storage.save(session);
      return session.user;
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map && data['message'] is String) {
        throw AuthFailure(data['message'] as String);
      }
      throw const AuthFailure(
          'Tidak dapat terhubung ke server. Periksa koneksi Anda.');
    }
  }

  Future<void> logout() async {
    try {
      await _authDio.post<void>('/auth/logout');
    } on DioException {
      // Sesi lokal tetap dihapus walaupun server tidak dapat dihubungi
    } finally {
      await _storage.clear();
    }
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    ref.watch(dioProvider),
    ref.watch(authDioProvider),
    ref.watch(sessionStorageProvider),
  ),
);
