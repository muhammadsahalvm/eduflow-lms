import 'package:flutter/material.dart';

import 'theme.dart';

/// The supplied A Square logo, used where the original brand asset is needed.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, required this.height, this.inverted = false});

  final double height;
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      inverted
          ? 'assets/brand/asquare_logo_white.png'
          : 'assets/brand/asquare_logo.png',
      height: height,
      width: height * 2,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
    );
  }
}

/// The EduFlow app mark: a blush gradient tile with a white monogram.
class EduFlowMark extends StatelessWidget {
  const EduFlowMark({super.key, this.size = 38});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.accent, AppColors.accent2],
        ),
        borderRadius: BorderRadius.circular(size * 0.32),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.16),
            blurRadius: size * 0.5,
            offset: Offset(0, size * 0.16),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        'e',
        style: TextStyle(
          fontFamily: AppFonts.display,
          fontSize: size * 0.58,
          fontWeight: FontWeight.w800,
          height: 1,
          color: Colors.white,
        ),
      ),
    );
  }
}

/// Mark + "EduFlow / Academy OS" lockup used in the shell, login and splash.
class EduFlowLockup extends StatelessWidget {
  const EduFlowLockup({
    super.key,
    this.markSize = 38,
    this.subtitle = 'Academy OS',
    this.showMark = true,
    this.inverted = false,
  });

  final double markSize;
  final String? subtitle;
  final bool showMark;
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    final ink = inverted ? Colors.white : AppColors.ink;
    final sub = inverted ? AppColors.pink200 : AppColors.muted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showMark) ...[
          EduFlowMark(size: markSize),
          const SizedBox(width: 10),
        ],
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'EduFlow',
              style: TextStyle(
                fontFamily: AppFonts.display,
                fontSize: markSize * 0.42,
                fontWeight: FontWeight.w800,
                height: 1.05,
                letterSpacing: -0.6,
                color: ink,
              ),
            ),
            if (subtitle != null)
              Text(
                subtitle!,
                style: TextStyle(
                  fontFamily: AppFonts.body,
                  fontSize: markSize * 0.26,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                  letterSpacing: 0.2,
                  color: sub,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
