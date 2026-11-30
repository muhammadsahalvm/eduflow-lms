import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api_client.dart';
import 'theme.dart';

/// Converts API and framework errors into language a learner can act on.
String friendlyError(Object? error) {
  if (error is ApiException) return error.message;
  final text = error?.toString().trim() ?? '';
  if (text.isEmpty || text == 'null') {
    return 'Something went wrong. Please try again.';
  }
  if (text.length > 160) return 'Something went wrong. Please try again.';
  return text;
}

/// One consistent, paper-white feedback surface for every mutation.
abstract final class AppFeedback {
  static void success(BuildContext context, String message) {
    HapticFeedback.lightImpact();
    _show(
      context,
      message,
      icon: Icons.check_circle_outline,
      color: AppColors.positive,
    );
  }

  static void info(BuildContext context, String message) {
    _show(context, message, icon: Icons.info_outline, color: AppColors.info);
  }

  static void error(
    BuildContext context,
    Object? error, {
    String? message,
    VoidCallback? onRetry,
  }) {
    HapticFeedback.mediumImpact();
    _show(
      context,
      message ?? friendlyError(error),
      icon: Icons.error_outline,
      color: AppColors.negative,
      actionLabel: onRetry == null ? null : 'Retry',
      onAction: onRetry,
    );
  }

  static void _show(
    BuildContext context,
    String message, {
    required IconData icon,
    required Color color,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            side: const BorderSide(color: AppColors.line),
          ),
          content: Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
          action: actionLabel == null || onAction == null
              ? null
              : SnackBarAction(label: actionLabel, onPressed: onAction),
        ),
      );
  }
}
