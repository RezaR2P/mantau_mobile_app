// ignore_for_file: deprecated_member_use
// ref.exists ditandai deprecated di Riverpod 3, tetapi pengganti yang disarankan
// analyzer belum terbukti di versi terpasang. Dipakai dulu sampai diverifikasi.
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/data/api_providers.dart';
import '../../features/auth/data/auth_interceptor.dart';
import '../../features/auth/data/session_storage.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/map/presentation/map_controller.dart';
import '../../features/notifications/presentation/notification_controller.dart';
import '../../features/vehicles/domain/vehicle.dart';
import '../../features/vehicles/presentation/vehicle_detail_screen.dart';
import '../../features/vehicles/presentation/vehicle_list_controller.dart';
import '../network/api_client.dart';
import 'realtime_client.dart';
import 'realtime_event.dart';

/// Keadaan sumber data untuk penanda LIVE di layar
enum RealtimeStatus {
  /// Sedang menyambung (belum perlu ditampilkan)
  connecting,

  /// Stream tersambung, data masuk seketika
  live,

  /// Stream putus, data diperbarui tiap 30 detik
  polling,
}

/// Dio khusus stream: tanpa receiveTimeout, tetap lewat AuthInterceptor
final realtimeDioProvider = Provider<Dio>((ref) {
  final expired = ref.watch(sessionExpiredProvider);
  final dio = Dio(BaseOptions(
    baseUrl: apiBaseUrl,
    connectTimeout: const Duration(seconds: 15),
  ));
  dio.interceptors.add(AuthInterceptor(
    storage: ref.watch(sessionStorageProvider),
    client: ref.watch(dioProvider),
    onSessionExpired: () => expired.value++,
  ));
  return dio;
});

const _fallbackInterval = Duration(seconds: 30);

/// Waktu tunggu sebelum menandai POLLING, supaya sambung ulang singkat
/// (misalnya saat deploy) tidak membuat penanda berkedip
const _pollingGrace = Duration(seconds: 6);

/// Menjalankan koneksi realtime selama aplikasi di layar depan, lalu
/// membagikan kejadian ke provider yang sedang hidup.
///
/// Saat stream putus, satu pemuat ulang 30 detik menggantikannya.
/// Di latar belakang tidak ada koneksi dan tidak ada polling.
class RealtimeController extends Notifier<RealtimeStatus>
    with WidgetsBindingObserver {
  RealtimeClient? _client;
  Timer? _fallback;
  Timer? _grace;
  Timer? _dashboardDebounce;
  bool _foreground = true;

  /// true jika data mungkin tertinggal (stream pernah putus atau aplikasi
  /// baru kembali dari latar belakang), jadi perlu muat ulang saat tersambung
  bool _needsRefresh = false;

  @override
  RealtimeStatus build() {
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() {
      WidgetsBinding.instance.removeObserver(this);
      _stopAll();
      _dashboardDebounce?.cancel();
    });

    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    // state tidak boleh diubah saat build
    if (_foreground) scheduleMicrotask(_start);
    return RealtimeStatus.connecting;
  }

  @override
  // `state` dipakai Notifier untuk status, jadi nama parameter sengaja berbeda
  // ignore: avoid_renaming_method_parameters
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (!ref.mounted) return;

    switch (lifecycle) {
      case AppLifecycleState.resumed:
        _foreground = true;
        _needsRefresh = true;
        _start();
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        _foreground = false;
        _stopAll();
        state = RealtimeStatus.connecting;
      case AppLifecycleState.inactive:
        break; // dialog sistem atau transisi, koneksi dibiarkan
    }
  }

  void _start() {
    if (!ref.mounted || !_foreground) return;
    _client ??= RealtimeClient(
      dio: ref.read(realtimeDioProvider),
      onEvent: _onEvent,
      onConnected: _onConnected,
      onDisconnected: _onDisconnected,
    );
    _client!.start();
  }

  void _stopAll() {
    _client?.stop();
    _client = null;
    _fallback?.cancel();
    _fallback = null;
    _grace?.cancel();
    _grace = null;
  }

  void _onConnected() {
    if (!ref.mounted) return;
    _grace?.cancel();
    _grace = null;
    _fallback?.cancel();
    _fallback = null;
    state = RealtimeStatus.live;

    // Ada jeda tanpa data: ambil data segar sekali
    if (_needsRefresh) {
      _needsRefresh = false;
      _refreshAll();
    }
  }

  void _onDisconnected() {
    if (!ref.mounted || !_foreground) return;
    _needsRefresh = true;

    if (state == RealtimeStatus.live) state = RealtimeStatus.connecting;
    _grace ??= Timer(_pollingGrace, () {
      if (ref.mounted && state != RealtimeStatus.live) {
        state = RealtimeStatus.polling;
      }
    });
    _fallback ??= Timer.periodic(_fallbackInterval, (_) {
      if (ref.mounted && _foreground) _refreshAll();
    });
  }

  void _onEvent(RealtimeEvent event) {
    if (!ref.mounted) return;

    switch (event) {
      case VehicleUpdated(:final vehicle):
        _applyVehicle(vehicle);
      case NotificationCreated(:final notification):
        ref.invalidate(unreadCountProvider);
        if (ref.exists(notificationListProvider)) {
          ref.read(notificationListProvider.notifier).prepend(notification);
        }
      default:
        break;
    }
  }

  void _applyVehicle(Vehicle vehicle) {
    if (ref.exists(liveMapProvider)) {
      ref.read(liveMapProvider.notifier).applyVehicle(vehicle);
    }
    if (ref.exists(vehicleListProvider)) {
      ref.read(vehicleListProvider.notifier).applyVehicle(vehicle);
    }
    // Detail kendaraan yang sedang dibuka ambil data lengkapnya
    if (ref.exists(vehicleDetailProvider(vehicle.id))) {
      ref.invalidate(vehicleDetailProvider(vehicle.id));
    }
    // Hitungan di Beranda berubah jarang; cukup sekali tiap beberapa detik
    if (ref.exists(dashboardStatsProvider)) {
      _dashboardDebounce?.cancel();
      _dashboardDebounce = Timer(const Duration(seconds: 2), () {
        if (ref.mounted) ref.invalidate(dashboardStatsProvider);
      });
    }
  }

  /// Muat ulang diam-diam semua layar yang sedang hidup
  void _refreshAll() {
    if (ref.exists(liveMapProvider)) {
      ref.read(liveMapProvider.notifier).poll();
    }
    if (ref.exists(vehicleListProvider)) {
      ref.read(vehicleListProvider.notifier).refreshSilently();
    }
    if (ref.exists(notificationListProvider)) {
      ref.read(notificationListProvider.notifier).poll();
    }
    ref.invalidate(unreadCountProvider);
    ref.invalidate(dashboardStatsProvider);
    ref.invalidate(vehicleDetailProvider);
  }
}

final realtimeProvider =
    NotifierProvider.autoDispose<RealtimeController, RealtimeStatus>(
  RealtimeController.new,
);
