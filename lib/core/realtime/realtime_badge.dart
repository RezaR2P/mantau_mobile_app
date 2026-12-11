import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../widgets/live_indicator.dart';
import 'realtime_controller.dart';

/// Penanda LIVE / POLLING 30 DTK untuk app bar. Tidak tampil saat menyambung.
class RealtimeBadge extends ConsumerWidget {
  const RealtimeBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = switch (ref.watch(realtimeProvider)) {
      RealtimeStatus.live => LiveMode.live,
      RealtimeStatus.polling => LiveMode.polling,
      RealtimeStatus.connecting => null,
    };
    if (mode == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(right: 16),
      child: Center(child: LiveIndicator(mode: mode)),
    );
  }
}
