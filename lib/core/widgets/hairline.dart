import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Garis pemisah 1 px.
class Hairline extends StatelessWidget {
  const Hairline({super.key, this.indent = 0, this.color = AppColors.line});

  final double indent;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(left: indent),
        child: SizedBox(
          height: 1,
          width: double.infinity,
          child: ColoredBox(color: color),
        ),
      );
}
