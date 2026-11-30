import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/user.dart';

class Session {
  const Session({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
  });

  final User user;
  final String accessToken;
  final String refreshToken;

  /// Bentuk `data` pada respons login sesuai kontrak API
  factory Session.fromApi(Map<String, dynamic> data) {
    final token = data['token'] as Map<String, dynamic>;
    return Session(
      user: User.fromJson(data['user'] as Map<String, dynamic>),
      accessToken: token['access_token'] as String,
      refreshToken: token['refresh_token'] as String,
    );
  }
}

class SessionStorage {
  const SessionStorage(this._storage);

  static const _key = 'session';
  final FlutterSecureStorage _storage;

  Future<void> save(Session session) => _storage.write(
        key: _key,
        value: jsonEncode({
          'user': session.user.toJson(),
          'token': {
            'access_token': session.accessToken,
            'refresh_token': session.refreshToken,
          },
        }),
      );

  Future<Session?> read() async {
    final raw = await _storage.read(key: _key);
    if (raw == null) return null;
    return Session.fromApi(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> clear() => _storage.delete(key: _key);
}

final sessionStorageProvider = Provider<SessionStorage>(
  (ref) => const SessionStorage(FlutterSecureStorage()),
);
