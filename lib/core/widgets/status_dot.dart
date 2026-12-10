import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Status = titik kecil + teks (bukan pill berwarna).
class StatusDot extends StatelessWidget {
  const StatusDot({
    super.key,
    required this.color,
    this.label,
    this.size = 8,
  });

  /// Dari nilai API: `active`, `idle`, `offline`, `alert`.
  factory StatusDot.forStatus(String status, {Key? key, bool showLabel = true}) {
    return StatusDot(
      key: key,
      color: AppColors.forStatus(status),
      label: showLabel ? labelFor(status) : null,
    );
  }

  final Color color;
  final String? label;
  final double size;

  static String labelFor(String status) => switch (status) {
        'active' => 'Bergerak',
        'idle' => 'Diam',
        'alert' => 'Peringatan',
        _ => 'Offline',
      };

  @override
  Widget build(BuildContext context) {
    final dot = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
    if (label == null) return dot;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        dot,
        const SizedBox(width: 6),
        Text(label!, style: AppText.label.copyWith(color: AppColors.ink2)),
      ],
    );
  }
}
