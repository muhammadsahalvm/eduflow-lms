import 'package:flutter/material.dart';

/// Motion tokens shared by the whole app.
///
/// Motion is deliberately short and directional. It never uses gradients,
/// blur or decorative effects; it only makes state changes legible.
abstract final class AppMotion {
  static const Duration quick = Duration(milliseconds: 160);
  static const Duration normal = Duration(milliseconds: 240);
  static const Curve curve = Curves.easeOutCubic;

  static bool reduced(BuildContext context) =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;
}

/// A Material-style page route with a quiet fade and lift.
class AppPageRoute<T> extends PageRouteBuilder<T> {
  AppPageRoute({required Widget child, super.settings, super.fullscreenDialog})
    : super(
        transitionDuration: AppMotion.normal,
        reverseTransitionDuration: AppMotion.quick,
        pageBuilder: (context, animation, secondaryAnimation) => child,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          if (AppMotion.reduced(context)) return child;
          final curved = CurvedAnimation(
            parent: animation,
            curve: AppMotion.curve,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.025),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      );
}

/// A gentle fade/lift used when the root auth state changes.
class AppStateSwitcher extends StatelessWidget {
  const AppStateSwitcher({
    super.key,
    required this.stateKey,
    required this.child,
  });

  final String stateKey;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (AppMotion.reduced(context)) return child;
    return TweenAnimationBuilder<double>(
      key: ValueKey(stateKey),
      tween: Tween<double>(begin: 0, end: 1),
      duration: AppMotion.normal,
      curve: AppMotion.curve,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, (1 - value) * 8),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
