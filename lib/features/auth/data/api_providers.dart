import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import 'auth_interceptor.dart';
import 'session_storage.dart';

/// Nilainya bertambah setiap kali sesi dinyatakan berakhir oleh server
final sessionExpiredProvider = Provider<ValueNotifier<int>>((ref) {
  final notifier = ValueNotifier(0);
  ref.onDispose(notifier.dispose);
  return notifier;
});

/// Dio untuk semua endpoint yang membutuhkan login
final authDioProvider = Provider<Dio>((ref) {
  final expired = ref.watch(sessionExpiredProvider);
  final dio = Dio(ref.watch(dioProvider).options.copyWith());
  dio.interceptors.add(AuthInterceptor(
    storage: ref.watch(sessionStorageProvider),
    client: ref.watch(dioProvider),
    onSessionExpired: () => expired.value++,
  ));
  return dio;
});
