import 'package:dio/dio.dart';

import 'session_storage.dart';

/// Menempelkan access token dan memperbaruinya saat server membalas 401.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this.storage,
    required this.client,
    required this.onSessionExpired,
  });

  final SessionStorage storage;

  /// Dio tanpa interceptor, untuk refresh dan mengulang request
  final Dio client;
  final void Function() onSessionExpired;

  /// Dipakai bersama agar refresh hanya berjalan satu kali pada satu waktu
  Future<Session?>? _refreshing;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      final session = await storage.read();
      if (session != null) {
        options.headers['Authorization'] = 'Bearer ${session.accessToken}';
      }
      handler.next(options);
    } catch (e) {
      handler.reject(DioException(requestOptions: options, error: e));
    }
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode != 401) return handler.next(err);

    try {
      var session = await storage.read();
      if (session == null) return handler.next(err);

      final options = err.requestOptions;
      // Jika token sudah diganti oleh request lain, cukup ulangi
      if (options.headers['Authorization'] == 'Bearer ${session.accessToken}') {
        session = await (_refreshing ??=
            _refresh(session).whenComplete(() => _refreshing = null));
        if (session == null) return handler.next(err);
      }

      options.headers['Authorization'] = 'Bearer ${session.accessToken}';
      handler.resolve(await client.fetch<dynamic>(options));
    } on DioException catch (e) {
      handler.next(e);
    } catch (e) {
      handler.next(DioException(requestOptions: err.requestOptions, error: e));
    }
  }

  Future<Session?> _refresh(Session current) async {
    try {
      final response = await client.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refresh_token': current.refreshToken},
      );
      final next =
          Session.fromApi(response.data!['data'] as Map<String, dynamic>);

      // Abaikan hasilnya jika user sudah keluar atau berganti sesi
      final stored = await storage.read();
      if (stored?.refreshToken != current.refreshToken) return null;

      await storage.save(next);
      return next;
    } on DioException catch (e) {
      // Gangguan jaringan atau server tidak boleh membuat user keluar
      if (e.response?.statusCode != 401) rethrow;
      await storage.clear();
      onSessionExpired();
      return null;
    }
  }
}
