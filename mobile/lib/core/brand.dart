import 'package:flutter/material.dart';

/// The supplied A Square logo, used everywhere the app needs a brand mark.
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
