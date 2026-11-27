import 'package:flutter/material.dart';

import '../core/brand.dart';
import '../core/theme.dart';

/// The first frame of the app: a quiet brand hold while the session restores.
/// Motion is decorative only; it never claims progress or results.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.message = 'Preparing your workspace…'});

  final String message;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entrance;
  late final AnimationController _sweep;

  @override
  void initState() {
    super.initState();
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _sweep = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (reduced) {
      _entrance.value = 1;
      _sweep.value = 1;
    } else {
      _entrance.forward();
      _sweep.repeat();
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Scaffold(
      backgroundColor: AppColors.paper,
      body: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: _SplashRules())),
          Center(
            child: AnimatedBuilder(
              animation: _entrance,
              builder: (context, child) {
                final t = Curves.easeOutCubic.transform(_entrance.value);
                return Opacity(
                  opacity: t,
                  child: Transform.translate(
                    offset: Offset(0, (1 - t) * 12),
                    child: child,
                  ),
                );
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const BrandMark(height: 44),
                  const SizedBox(height: 18),
                  const Text(
                    'EduFlow',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'ACADEMY OS',
                    style: TextStyle(
                      fontFamily: AppFonts.outlier,
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 36),
                  SizedBox(
                    width: 180,
                    child: AnimatedBuilder(
                      animation: _sweep,
                      builder: (context, _) {
                        final t = reduced
                            ? 1.0
                            : Curves.easeInOut.transform(
                                _sweep.value.clamp(0.0, 1.0),
                              );
                        return Container(
                          height: 2,
                          color: AppColors.paper3,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            widthFactor: 0.15 + (0.85 * t),
                            child: Container(color: AppColors.accent),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    widget.message,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 24,
            child: Center(
              child: Text(
                'EduFlow LMS · v1.0.0',
                style: TextStyle(fontSize: 11, color: AppColors.muted),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SplashRules extends CustomPainter {
  const _SplashRules();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.line.withValues(alpha: 0.35)
      ..strokeWidth = 1;
    for (var x = 24.0; x < size.width; x += 48) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    canvas.drawLine(
      Offset(0, size.height - 1),
      Offset(size.width, size.height - 1),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _SplashRules oldDelegate) => false;
}
