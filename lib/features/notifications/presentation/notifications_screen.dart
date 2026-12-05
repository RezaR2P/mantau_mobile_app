import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../vehicles/presentation/vehicle_card.dart' show timeAgo;
import '../domain/app_notification.dart';
import 'notification_controller.dart';

extension on NotificationType {
  IconData get icon => switch (this) {
        NotificationType.geofenceEnter => LucideIcons.logIn,
        NotificationType.geofenceExit => LucideIcons.logOut,
        NotificationType.deviceOffline => LucideIcons.wifiOff,
        NotificationType.other => LucideIcons.bell,
      };
}

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _poll());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Memuat ulang hanya saat tab Notifikasi terlihat dan aplikasi aktif
  void _poll() {
    final path = GoRouter.of(context)
        .routerDelegate
        .currentConfiguration
        .last
        .matchedLocation;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (path != '/alerts' ||
        (lifecycle != null && lifecycle != AppLifecycleState.resumed)) {
      return;
    }
    ref.read(notificationListProvider.notifier).poll();
    ref.invalidate(unreadCountProvider);
  }

  Future<void> _refresh() async {
    try {
      ref.invalidate(notificationListProvider);
      ref.invalidate(unreadCountProvider);
      await ref.read(notificationListProvider.future);
    } catch (_) {
      // Pesan error sudah ditampilkan oleh daftar
    }
  }

  Future<void> _markAllRead() async {
    try {
      await ref.read(notificationListProvider.notifier).markAllRead();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menandai semua dibaca')),
      );
    }
  }

  void _open(AppNotification item) {
    ref.read(notificationListProvider.notifier).markRead(item.id);
    final vehicleId = item.vehicleId;
    if (vehicleId != null) context.push('/vehicle/$vehicleId');
  }

  @override
  Widget build(BuildContext context) {
    final unreadOnly = ref.watch(notificationFilterProvider);
    final list = ref.watch(notificationListProvider);
    final unread = ref.watch(unreadCountProvider).value ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifikasi'),
        actions: [
          IconButton(
            tooltip: 'Tandai semua dibaca',
            icon: const Icon(LucideIcons.checkCheck),
            onPressed: unread > 0 ? _markAllRead : null,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md, vertical: AppSpacing.sm),
            child: Row(
              children: [
                for (final option in const [false, true])
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: ChoiceChip(
                      label: Text(option ? 'Belum dibaca' : 'Semua'),
                      selected: unreadOnly == option,
                      showCheckmark: false,
                      onSelected: (_) => ref
                          .read(notificationFilterProvider.notifier)
                          .setUnreadOnly(option),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: list.when(
                skipLoadingOnRefresh: true,
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => _Message(
                  text: 'Gagal memuat notifikasi',
                  action: OutlinedButton(
                    onPressed: () => ref.invalidate(notificationListProvider),
                    child: const Text('Coba lagi'),
                  ),
                ),
                data: _buildList,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(NotificationListState data) {
    if (data.items.isEmpty) {
      return _Message(
        text: ref.read(notificationFilterProvider)
            ? 'Semua notifikasi sudah dibaca'
            : 'Belum ada notifikasi',
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: data.items.length + (data.hasMore ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        if (index < data.items.length) {
          final item = data.items[index];
          return _NotificationTile(item: item, onTap: () => _open(item));
        }
        if (data.isLoadingMore) {
          return const Center(child: CircularProgressIndicator());
        }
        return OutlinedButton(
          onPressed: () => ref.read(notificationListProvider.notifier).loadMore(),
          child: Text(data.loadMoreFailed
              ? 'Gagal memuat, coba lagi'
              : 'Muat lebih banyak'),
        );
      },
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item, required this.onTap});

  final AppNotification item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: item.isRead ? AppColors.surface : AppColors.brand50,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(
              color: item.isRead ? AppColors.borderSoft : AppColors.brand400,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: item.isRead ? AppColors.canvas : AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                ),
                child: Icon(item.type.icon, color: AppColors.brand500),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: text.titleLarge?.copyWith(
                        fontSize: 15,
                        fontWeight:
                            item.isRead ? FontWeight.w500 : FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(item.message, style: text.bodyMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Text(timeAgo(item.createdAt), style: text.labelMedium),
                  ],
                ),
              ),
              if (!item.isRead)
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.only(top: AppSpacing.xs),
                  decoration: const BoxDecoration(
                    color: AppColors.brand500,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pesan yang tetap bisa ditarik untuk memuat ulang
class _Message extends StatelessWidget {
  const _Message({required this.text, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.xl),
      children: [
        Text(text, textAlign: TextAlign.center),
        if (action != null) ...[const SizedBox(height: AppSpacing.md), action!],
      ],
    );
  }
}
