import 'package:flutter/material.dart';



import '../../../core/widgets/app_list_row.dart';
import '../../../core/widgets/group_panel.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/metric_text.dart';
import '../../../core/widgets/plate_badge.dart';
import '../domain/vehicle.dart';
import 'status_pill.dart';
import 'vehicle_type_icon.dart';

String timeAgo(DateTime time, {DateTime? now}) {
  final difference = (now ?? DateTime.now()).difference(time);
  if (difference.inMinutes < 1) return 'Baru saja';
  if (difference.inHours < 1) return '${difference.inMinutes} menit lalu';
  if (difference.inDays < 1) return '${difference.inHours} jam lalu';
  return '${difference.inDays} hari lalu';
}

/// Satu baris kendaraan. Dipakai di dalam [GroupPanel] pada daftar
/// (banyak baris, satu panel) atau dibungkus [VehicleCard] untuk satu item.
class VehicleRow extends StatelessWidget {
  const VehicleRow({super.key, required this.vehicle, this.onTap});

  final Vehicle vehicle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final location = vehicle.location;
    // Kecepatan lama tidak ditampilkan untuk kendaraan offline
    final speed = vehicle.status == VehicleStatus.offline
        ? null
        : location?.speedKmh;

    return AppListRow(
      icon: vehicle.type.icon,
      title: vehicle.name,
      subtitleWidget: Row(
        children: [
          PlateBadge(vehicle.plateNumber),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              location == null
                  ? 'Belum ada data lokasi'
                  : timeAgo(location.updatedAt),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption,
            ),
          ),
        ],
      ),
      trailing: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (speed != null) ...[
            MetricText('${speed.round()}', unit: 'km/j'),
            const SizedBox(height: 3),
          ],
          StatusPill(status: vehicle.status),
        ],
      ),
      showChevron: onTap != null,
      onTap: onTap,
    );
  }
}

/// Satu kendaraan dalam panelnya sendiri (kartu peta, kepala detail).
class VehicleCard extends StatelessWidget {
  const VehicleCard({super.key, required this.vehicle, this.onTap});

  final Vehicle vehicle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GroupPanel(
      children: [VehicleRow(vehicle: vehicle, onTap: onTap)],
    );
  }
}
