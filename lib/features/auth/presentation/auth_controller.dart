import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/api_providers.dart';
import '../data/auth_repository.dart';
import '../domain/user.dart';

/// State bernilai null berarti belum login
class AuthController extends AsyncNotifier<User?> {
  @override
  Future<User?> build() async {
    final expired = ref.watch(sessionExpiredProvider);
    void onExpired() => state = const AsyncData(null);
    expired.addListener(onExpired);
    ref.onDispose(() => expired.removeListener(onExpired));

    try {
      return await ref.read(authRepositoryProvider).restore();
    } catch (e) {
      debugPrint('Gagal memulihkan sesi: $e');
      return null;
    }
  }

  Future<void> login(String email, String password) async {
    final user = await ref.read(authRepositoryProvider).login(email, password);
    state = AsyncData(user);
  }

  Future<void> register(String name, String email, String password) async {
    final user =
        await ref.read(authRepositoryProvider).register(name, email, password);
    state = AsyncData(user);
  }

  Future<void> logout() async {
    try {
      await ref.read(authRepositoryProvider).logout();
    } catch (e) {
      debugPrint('Gagal menghapus sesi: $e');
    }
    state = const AsyncData(null);
  }
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, User?>(AuthController.new);
