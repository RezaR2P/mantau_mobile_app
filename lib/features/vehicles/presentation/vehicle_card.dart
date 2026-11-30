import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../domain/vehicle.dart';
import 'status_pill.dart';

String timeAgo(DateTime time, {DateTime? now}) {
  final difference = (now ?? DateTime.now()).difference(time);
  if (difference.inMinutes < 1) return 'Baru saja';
  if (difference.inHours < 1) return '${difference.inMinutes} menit lalu';
  if (difference.inDays < 1) return '${difference.inHours} jam lalu';
  return '${difference.inDays} hari lalu';
}

class VehicleCard extends StatelessWidget {
  const VehicleCard({super.key, required this.vehicle});

  final Vehicle vehicle;

  IconData get _icon => switch (vehicle.type) {
        VehicleType.car => LucideIcons.car,
        VehicleType.motorcycle => LucideIcons.bike,
        VehicleType.truck => LucideIcons.truck,
        VehicleType.bus => LucideIcons.bus,
        VehicleType.other => LucideIcons.carFront,
      };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final location = vehicle.location;
    // Kecepatan lama tidak ditampilkan untuk kendaraan offline
    final speed = vehicle.status == VehicleStatus.offline
        ? null
        : location?.speedKmh;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(
              color: Color(0x0F0F172A), blurRadius: 3, offset: Offset(0, 1)),
          BoxShadow(
              color: Color(0x080F172A), blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.brand50,
              borderRadius: BorderRadius.circular(AppRadius.control),
            ),
            child: Icon(_icon, color: AppColors.brand500),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        vehicle.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleLarge?.copyWith(fontSize: 16),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    StatusPill(status: vehicle.status),
                  ],
                ),
                Text(
                  '${vehicle.plateNumber} · ${vehicle.type.label}',
                  style: text.bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  location == null
                      ? 'Belum ada data lokasi'
                      : [
                          if (speed != null) '${speed.round()} km/jam',
                          timeAgo(location.updatedAt),
                        ].join(' · '),
                  style: text.labelMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
