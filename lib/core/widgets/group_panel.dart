import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'hairline.dart';

/// Satu panel putih berisi banyak baris, dipisah garis tipis.
/// Pengganti "satu kartu per item".
class GroupPanel extends StatelessWidget {
  const GroupPanel({super.key, required this.children, this.dividerIndent = 0});

  final List<Widget> children;
  final double dividerIndent;

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) items.add(Hairline(indent: dividerIndent));
      items.add(children[i]);
    }
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: items),
    );
  }
}
