import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import 'widgets.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: brandGradient),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              BrandMark(),
              SizedBox(height: 32),
              CircularProgressIndicator(color: AppColors.surface),
            ],
          ),
        ),
      ),
    );
  }
}
