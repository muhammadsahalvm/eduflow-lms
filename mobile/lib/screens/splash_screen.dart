import 'package:flutter/material.dart';

import '../core/brand.dart';
import '../core/theme.dart';

/// The first frame of the app while the saved session is restored.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key, this.message = 'Preparing your workspace…'});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const BrandMark(height: 44),
            const SizedBox(height: 20),
            const Text(
              'EduFlow',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: 160,
              height: 2,
              child: LinearProgressIndicator(
                backgroundColor: AppColors.neutralSoft,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(height: 14),
            Text(message, style: AppTextStyles.caption),
          ],
        ),
      ),
    );
  }
}
