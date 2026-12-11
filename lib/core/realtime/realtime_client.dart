import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'realtime_event.dart';
import 'sse_parser.dart';

/// Menjaga satu koneksi SSE ke `GET /v1/stream`.
///
/// Tersambung ulang otomatis dengan jeda yang makin panjang (maksimal 30 detik)
/// dan memutus koneksi yang diam lebih lama dari [stallTimeout]
/// (server mengirim `: ping` tiap 25 detik).
class RealtimeClient {
  RealtimeClient({
    required this.dio,
    required this.onEvent,
    required this.onConnected,
    required this.onDisconnected,
    this.stallTimeout = const Duration(seconds: 70),
    Future<void> Function(Duration)? sleep,
    Random? random,
  })  : _sleep = sleep ?? Future<void>.delayed,
        _random = random ?? Random();

  /// Dio dengan AuthInterceptor dan tanpa receiveTimeout
  final Dio dio;
  final void Function(RealtimeEvent event) onEvent;

  /// Dipanggil setelah event `ready` diterima
  final void Function() onConnected;
  final void Function() onDisconnected;
  final Duration stallTimeout;

  final Future<void> Function(Duration) _sleep;
  final Random _random;

  CancelToken? _token;

  bool get isRunning => _token != null && !_token!.isCancelled;

  void start() {
    if (isRunning) return;
    final token = CancelToken();
    _token = token;
    unawaited(_run(token));
  }

  void stop() {
    _token?.cancel('stop');
    _token = null;
  }

  /// Jeda sebelum sambung ulang. [failures] 0 berarti koneksi tadi sempat sehat.
  @visibleForTesting
  Duration backoff(int failures) {
    if (failures <= 0) return const Duration(seconds: 1);
    final seconds = min(30, 1 << min(failures, 5)); // 2, 4, 8, 16, 30
    final jitter = _random.nextInt(seconds * 250 + 1); // sampai 25%
    return Duration(seconds: seconds, milliseconds: jitter);
  }

  Future<void> _run(CancelToken token) async {
    var failures = 0;

    while (!token.isCancelled) {
      var connected = false;

      try {
        final response = await dio.get<ResponseBody>(
          '/stream',
          cancelToken: token,
          options: Options(
            responseType: ResponseType.stream,
            headers: {'Accept': 'text/event-stream'},
          ),
        );

        final bytes = response.data!.stream.timeout(
          stallTimeout,
          onTimeout: (sink) {
            sink.addError(TimeoutException('Stream realtime diam terlalu lama'));
            sink.close();
          },
        );

        await for (final message in parseSse(utf8.decoder.bind(bytes))) {
          if (token.isCancelled) break;

          final event = parseRealtimeEvent(message);
          if (event == null) continue;

          if (event is RealtimeReady) {
            connected = true;
            failures = 0;
            onConnected();
          }
          onEvent(event);

          // Server meminta kita menyambung ulang
          if (event is RealtimeExpired || event is RealtimeShutdown) break;
        }
      } on DioException catch (e) {
        if (CancelToken.isCancel(e) || token.isCancelled) break;
        debugPrint('Realtime terputus: ${e.type} ${e.response?.statusCode}');
      } catch (e) {
        if (token.isCancelled) break;
        debugPrint('Realtime terputus: $e');
      }

      if (token.isCancelled) break;

      onDisconnected();
      if (!connected) failures++;
      await _sleep(backoff(connected ? 0 : failures));
    }
  }
}
