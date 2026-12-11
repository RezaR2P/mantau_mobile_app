import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mantau/core/realtime/realtime_client.dart';
import 'package:mantau/core/realtime/realtime_event.dart';

/// Adapter palsu: tiap permintaan mengambil satu jawaban dari antrean
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.responses);

  final List<ResponseBody Function()> responses;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final index = calls++;
    if (index >= responses.length) {
      // Setelah antrean habis, koneksi tergantung sampai dibatalkan
      await (cancelFuture ?? Completer<void>().future);
      throw DioException.requestCancelled(
          requestOptions: options, reason: 'selesai');
    }
    return responses[index]();
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody sse(String text, {int status = 200}) => ResponseBody(
      Stream.value(Uint8List.fromList(utf8.encode(text))),
      status,
      headers: {
        Headers.contentTypeHeader: ['text/event-stream'],
      },
    );

const _ready = 'event: ready\ndata: {"heartbeat_seconds":25}\n\n';
const _vehicle = 'event: vehicle.updated\ndata: {"vehicle":{"id":"vhc_001",'
    '"name":"A","plate_number":"B 1","type":"car","device_id":null,'
    '"status":"idle","location":null,"stats":null}}\n\n';

void main() {
  late List<String> log;
  late List<RealtimeEvent> events;

  RealtimeClient build(_FakeAdapter adapter, {Future<void> Function(Duration)? sleep}) {
    final dio = Dio(BaseOptions(baseUrl: 'http://test/v1'))
      ..httpClientAdapter = adapter;
    return RealtimeClient(
      dio: dio,
      onEvent: events.add,
      onConnected: () => log.add('connected'),
      onDisconnected: () => log.add('disconnected'),
      sleep: sleep ?? (_) async {},
    );
  }

  setUp(() {
    log = [];
    events = [];
  });

  test('menerima event lalu menyambung ulang saat stream selesai', () async {
    final adapter = _FakeAdapter([
      () => sse(_ready + _vehicle),
      () => sse(_ready),
    ]);
    final client = build(adapter)..start();

    // Beri waktu loop menjalankan dua sambungan
    await Future<void>.delayed(const Duration(milliseconds: 100));
    client.stop();

    expect(adapter.calls, greaterThanOrEqualTo(2));
    expect(events.whereType<VehicleUpdated>(), hasLength(1));
    expect(log.take(3), ['connected', 'disconnected', 'connected']);
  });

  test('galat server memicu sambung ulang tanpa melempar', () async {
    final adapter = _FakeAdapter([
      () => sse('{"status":"error"}', status: 429),
      () => sse(_ready),
    ]);
    final client = build(adapter)..start();

    await Future<void>.delayed(const Duration(milliseconds: 100));
    client.stop();

    expect(log, contains('connected'));
    expect(log.first, 'disconnected');
  });

  test('event expired menutup sambungan dan segera menyambung lagi', () async {
    final adapter = _FakeAdapter([
      () => sse('${_ready}event: expired\ndata: {}\n\n$_vehicle'),
      () => sse(_ready),
    ]);
    final client = build(adapter)..start();

    await Future<void>.delayed(const Duration(milliseconds: 100));
    client.stop();

    expect(events.whereType<RealtimeExpired>(), hasLength(1));
    // Bingkai sesudah expired tidak diproses
    expect(events.whereType<VehicleUpdated>(), isEmpty);
    expect(adapter.calls, greaterThanOrEqualTo(2));
  });

  test('stop menghentikan percobaan berikutnya', () async {
    final adapter = _FakeAdapter([() => sse(_ready)]);
    final client = build(adapter)..start();

    await Future<void>.delayed(const Duration(milliseconds: 50));
    client.stop();
    final calls = adapter.calls;
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(adapter.calls, calls);
    expect(client.isRunning, isFalse);
  });

  test('jeda sambung ulang bertambah dan dibatasi 30 detik', () {
    final client = build(_FakeAdapter([]));

    expect(client.backoff(0), const Duration(seconds: 1));
    final delays = [for (var i = 1; i <= 8; i++) client.backoff(i)];
    for (final delay in delays) {
      expect(delay, lessThanOrEqualTo(const Duration(seconds: 38)));
      expect(delay, greaterThanOrEqualTo(const Duration(seconds: 2)));
    }
    expect(delays[1], greaterThanOrEqualTo(const Duration(seconds: 4)));
    expect(delays.last, greaterThanOrEqualTo(const Duration(seconds: 30)));
  });
}
