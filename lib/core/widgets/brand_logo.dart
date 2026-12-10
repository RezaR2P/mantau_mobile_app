import 'package:flutter/material.dart';

/// Logo hanya untuk login, splash, dan ikon aplikasi.
/// Jangan dipakai di app bar atau layar dalam.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.lockup = true, this.width = 180});

  /// true: emblem + tulisan MANTAU; false: emblem saja.
  final bool lockup;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      lockup
          ? 'assets/brand/mantau-logo-lockup.png'
          : 'assets/brand/mantau-logo-mark.png',
      width: width,
      fit: BoxFit.contain,
      semanticLabel: 'Mantau GPS Tracker',
      errorBuilder: (_, _, _) => SizedBox(width: width),
    );
  }
}
