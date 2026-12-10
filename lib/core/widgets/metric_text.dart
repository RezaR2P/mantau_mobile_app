import 'package:flutter/material.dart';

import '../theme/app_text.dart';

/// Angka data (kecepatan, jam, koordinat, plat): tebal, lebar angka tetap.
class MetricText extends StatelessWidget {
  const MetricText(this.value, {super.key, this.unit, this.large = false});

  final String value;
  final String? unit;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final base = large ? AppText.metricLarge : AppText.metric;
    return Text.rich(
      TextSpan(
        text: value,
        style: base,
        children: [
          if (unit != null)
            TextSpan(
              text: ' $unit',
              style: AppText.caption.copyWith(fontWeight: FontWeight.w500),
            ),
        ],
      ),
    );
  }
}
