import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/group_panel.dart';
import '../../vehicles/presentation/vehicle_card.dart' show timeAgo;
import '../domain/app_notification.dart';
import 'notification_controller.dart';

extension on NotificationType {
  IconData get icon => switch (this) {
        NotificationType.geofenceEnter => PhosphorIconsRegular.signIn,
        NotificationType.geofenceExit => PhosphorIconsRegular.signOut,
        NotificationType.deviceOffline => PhosphorIconsRegular.wifiSlash,
        NotificationType.other => PhosphorIconsRegular.bell,
      };
}

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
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
            icon: const Icon(PhosphorIconsRegular.checks),
            onPressed: unread > 0 ? _markAllRead : null,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.md, AppSpacing.xs, AppSpacing.md, AppSpacing.sm),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  const ButtonSegment(value: false, label: Text('Semua')),
                  ButtonSegment(
                    value: true,
                    label: Text(unread > 0
                        ? 'Belum dibaca ($unread)'
                        : 'Belum dibaca'),
                  ),
                ],
                selected: {unreadOnly},
                onSelectionChanged: (selection) => ref
                    .read(notificationFilterProvider.notifier)
                    .setUnreadOnly(selection.first),
              ),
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

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.md, 0, AppSpacing.md, AppSpacing.lg),
      children: [
        GroupPanel(
          children: [
            for (final item in data.items)
              _NotificationRow(item: item, onTap: () => _open(item)),
          ],
        ),
        if (data.hasMore) ...[
          const SizedBox(height: AppSpacing.md),
          if (data.isLoadingMore)
            const Center(child: CircularProgressIndicator())
          else
            OutlinedButton(
              onPressed: () =>
                  ref.read(notificationListProvider.notifier).loadMore(),
              child: Text(data.loadMoreFailed
                  ? 'Gagal memuat, coba lagi'
                  : 'Muat lebih banyak'),
            ),
        ],
      ],
    );
  }
}

/// Baris notifikasi. Belum dibaca: judul tebal dan titik aksen di kanan.
class _NotificationRow extends StatelessWidget {
  const _NotificationRow({required this.item, required this.onTap});

  final AppNotification item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(
                  item.type.icon,
                  size: 22,
                  color: item.isRead ? AppColors.ink3 : AppColors.ink2,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: AppText.bodyStrong.copyWith(
                        fontWeight:
                            item.isRead ? FontWeight.w500 : FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(item.message, style: AppText.body),
                    const SizedBox(height: 4),
                    Text(timeAgo(item.createdAt), style: AppText.caption),
                  ],
                ),
              ),
              if (!item.isRead)
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(top: 6, left: AppSpacing.sm),
                  decoration: const BoxDecoration(
                    color: AppColors.accent,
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
        Text(text, textAlign: TextAlign.center, style: AppText.body),
        if (action != null) ...[const SizedBox(height: AppSpacing.md), action!],
      ],
    );
  }
}
