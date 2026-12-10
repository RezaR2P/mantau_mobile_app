import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

enum LiveMode { live, polling, offline }

/// Penanda sumber data: LIVE (SSE), POLLING 30 DTK (cadangan), atau OFFLINE.
class LiveIndicator extends StatelessWidget {
  const LiveIndicator({super.key, required this.mode});

  final LiveMode mode;

  @override
  Widget build(BuildContext context) {
    final (color, text) = switch (mode) {
      LiveMode.live => (AppColors.moving, 'LIVE'),
      LiveMode.polling => (AppColors.idle, 'POLLING 30 DTK'),
      LiveMode.offline => (AppColors.offline, 'OFFLINE'),
    };
    return Semantics(
      label: 'Status data: $text',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style: AppText.label.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: AppColors.ink2,
            ),
          ),
        ],
      ),
    );
  }
}
