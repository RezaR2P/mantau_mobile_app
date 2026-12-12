import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_controller.dart';
import '../data/notification_repository.dart';
import '../domain/app_notification.dart';

/// Jumlah notifikasi belum dibaca untuk lencana di navigasi bawah
final unreadCountProvider = FutureProvider<int>(
  (ref) async {
    // Ikut dihitung ulang saat pengguna berganti, dan 0 saat belum login
    final userId =
        ref.watch(authControllerProvider.select((auth) => auth.value?.id));
    if (userId == null) return 0;
    return ref.watch(notificationRepositoryProvider).unreadCount();
  },
  retry: (_, _) => null,
);

class NotificationFilterController extends Notifier<bool> {
  /// Layar dibuka pada tab Belum dibaca; Semua tinggal satu ketukan
  @override
  bool build() => true;

  void setUnreadOnly(bool value) => state = value;
}

/// true berarti hanya notifikasi yang belum dibaca
final notificationFilterProvider =
    NotifierProvider.autoDispose<NotificationFilterController, bool>(
  NotificationFilterController.new,
);

class NotificationListState {
  const NotificationListState({
    required this.items,
    required this.page,
    required this.totalPages,
    this.isLoadingMore = false,
    this.loadMoreFailed = false,
  });

  factory NotificationListState.fromPage(NotificationPage page) =>
      NotificationListState(
        items: page.items,
        page: page.page,
        totalPages: page.totalPages,
      );

  final List<AppNotification> items;
  final int page;
  final int totalPages;
  final bool isLoadingMore;
  final bool loadMoreFailed;

  bool get hasMore => page < totalPages;

  NotificationListState copyWith({
    List<AppNotification>? items,
    bool? isLoadingMore,
    bool? loadMoreFailed,
  }) =>
      NotificationListState(
        items: items ?? this.items,
        page: page,
        totalPages: totalPages,
        isLoadingMore: isLoadingMore ?? this.isLoadingMore,
        loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
      );
}

class NotificationListController extends AsyncNotifier<NotificationListState> {
  @override
  Future<NotificationListState> build() async {
    final unreadOnly = ref.watch(notificationFilterProvider);
    final page = await ref
        .watch(notificationRepositoryProvider)
        .fetch(unreadOnly: unreadOnly);
    return NotificationListState.fromPage(page);
  }

  /// Menambahkan notifikasi baru dari stream realtime di urutan teratas
  void prepend(AppNotification item) {
    final current = state.value;
    if (current == null || current.isLoadingMore) return;
    if (current.items.any((existing) => existing.id == item.id)) return;

    state = AsyncData(current.copyWith(items: [item, ...current.items]));
  }

  /// Memuat halaman pertama secara diam-diam, hanya jika belum memuat halaman lain
  Future<void> poll() async {
    final current = state.value;
    if (state.isLoading ||
        current == null ||
        current.isLoadingMore ||
        current.page > 1) {
      return;
    }

    try {
      final page = await ref
          .read(notificationRepositoryProvider)
          .fetch(unreadOnly: ref.read(notificationFilterProvider));
      if (!ref.mounted || state.isLoading || state.value != current) return;
      state = AsyncData(NotificationListState.fromPage(page));
    } catch (e) {
      debugPrint('Gagal memperbarui notifikasi: $e');
    }
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (state.isLoading ||
        current == null ||
        current.isLoadingMore ||
        !current.hasMore) {
      return;
    }

    final pending = current.copyWith(isLoadingMore: true, loadMoreFailed: false);
    state = AsyncData(pending);

    try {
      final page = await ref.read(notificationRepositoryProvider).fetch(
            unreadOnly: ref.read(notificationFilterProvider),
            page: current.page + 1,
          );
      if (!ref.mounted || state.isLoading || state.value != pending) return;

      final knownIds = current.items.map((item) => item.id).toSet();
      state = AsyncData(NotificationListState(
        items: [
          ...current.items,
          ...page.items.where((item) => !knownIds.contains(item.id)),
        ],
        page: page.page,
        totalPages: page.totalPages,
      ));
    } catch (e) {
      debugPrint('Gagal memuat halaman berikutnya: $e');
      if (!ref.mounted || state.isLoading || state.value != pending) return;
      state = AsyncData(
          current.copyWith(isLoadingMore: false, loadMoreFailed: true));
    }
  }

  void _setRead(String id, bool isRead) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(current.copyWith(items: [
      for (final item in current.items)
        item.id == id ? item.copyWith(isRead: isRead) : item,
    ]));
  }

  Future<void> markRead(String id) async {
    final target = state.value?.items.where((item) => item.id == id).firstOrNull;
    if (target == null || target.isRead) return;

    _setRead(id, true);
    try {
      await ref.read(notificationRepositoryProvider).markRead(id);
    } catch (e) {
      debugPrint('Gagal menandai dibaca: $e');
      if (ref.mounted) _setRead(id, false);
    }
    if (ref.mounted) ref.invalidate(unreadCountProvider);
  }

  /// Melempar error jika gagal agar layar bisa memberi tahu pengguna
  Future<void> markAllRead() async {
    await ref.read(notificationRepositoryProvider).markAllRead();
    if (!ref.mounted) return;

    final current = state.value;
    if (current != null) {
      state = AsyncData(current.copyWith(items: [
        for (final item in current.items) item.copyWith(isRead: true),
      ]));
    }
    ref.invalidate(unreadCountProvider);
  }
}

final notificationListProvider = AsyncNotifierProvider.autoDispose<
    NotificationListController, NotificationListState>(
  NotificationListController.new,
  retry: (_, _) => null,
);
