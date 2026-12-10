import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/design/presentation/design_preview_screen.dart';
import '../../features/devices/presentation/device_form_screen.dart';
import '../../features/devices/presentation/device_list_screen.dart';
import '../../features/geofence/presentation/geofence_form_screen.dart';
import '../../features/geofence/presentation/geofence_list_screen.dart';
import '../../features/history/presentation/history_screen.dart';
import '../../features/map/presentation/map_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/shell/presentation/app_shell.dart';
import '../../features/vehicles/presentation/vehicle_detail_screen.dart';
import '../../features/vehicles/presentation/vehicle_form_screen.dart';
import '../../features/vehicles/presentation/vehicle_list_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(authControllerProvider, (_, _) => refresh.value++);

  final router = GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final String target;
      if (auth.isLoading) {
        target = '/splash';
      } else if (auth.value == null) {
        target = '/login';
      } else {
        // Sudah login: keluar dari splash atau login, selain itu biarkan
        const publicPaths = ['/splash', '/login', '/register'];
        return publicPaths.contains(state.matchedLocation) ? '/home' : null;
      }
      // Belum login: halaman daftar boleh dibuka selain halaman masuk
      if (target == '/login' && state.matchedLocation == '/register') {
        return null;
      }
      return state.matchedLocation == target ? null : target;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
      if (kDebugMode)
        GoRoute(
          path: '/design',
          builder: (_, _) => const DesignPreviewScreen(),
        ),
      // Di luar shell agar tampil penuh tanpa navigasi bawah
      GoRoute(
        path: '/vehicle/:id',
        builder: (_, state) =>
            VehicleDetailScreen(vehicleId: state.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'history',
            builder: (_, state) =>
                HistoryScreen(vehicleId: state.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: '/geofences',
        builder: (_, _) => const GeofenceListScreen(),
        routes: [
          // 'new' harus sebelum ':id' agar tidak dianggap sebagai id
          GoRoute(path: 'new', builder: (_, _) => const GeofenceFormScreen()),
          GoRoute(
            path: ':id',
            builder: (_, state) =>
                GeofenceFormScreen(geofenceId: state.pathParameters['id']),
          ),
        ],
      ),
      // Tidak memakai /vehicles/new agar tidak bertabrakan dengan tab Kendaraan
      GoRoute(
        path: '/add-vehicle',
        builder: (_, _) => const VehicleFormScreen(),
      ),
      GoRoute(
        path: '/devices',
        builder: (_, _) => const DeviceListScreen(),
        routes: [
          GoRoute(path: 'new', builder: (_, _) => const DeviceFormScreen()),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (_, _) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/map', builder: (_, _) => const MapScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/vehicles',
                builder: (_, _) => const VehicleListScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/alerts',
                builder: (_, _) => const NotificationsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (_, _) => const ProfileScreen(),
              ),
              GoRoute(
                path: '/design',
                builder: (context, state) => const DesignPreviewScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
