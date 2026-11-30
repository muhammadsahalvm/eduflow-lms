import 'package:flutter/material.dart';

import '../models/models.dart';
import 'feedback.dart';
import 'format.dart';
import 'motion.dart';
import 'theme.dart';

class ScreenPadding extends StatelessWidget {
  const ScreenPadding({super.key, required this.child, this.horizontal = 16});

  final Widget child;
  final double horizontal;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        horizontal,
        AppSpacing.md,
        horizontal,
        AppSpacing.xl,
      ),
      child: child,
    );
  }
}

/// A short, reduced-motion-aware reveal for above-the-fold content.
class Entrance extends StatelessWidget {
  const Entrance({
    super.key,
    required this.child,
    this.delay = 0,
    this.duration = AppMotion.quick,
    this.offset = 8,
  });

  final Widget child;
  final int delay;
  final Duration duration;
  final double offset;

  @override
  Widget build(BuildContext context) {
    if (AppMotion.reduced(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: duration + Duration(milliseconds: delay),
      curve: AppMotion.curve,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, (1 - value) * offset),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// One hero block per page: role/eyebrow, title and a single supporting line.
class PageHero extends StatelessWidget {
  const PageHero({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.action,
  });

  final String title;
  final String? eyebrow;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (eyebrow != null) ...[
                  Text(
                    eyebrow!.toUpperCase(),
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
                Text(title, style: AppTextStyles.heading),
                if (subtitle != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(subtitle!, style: AppTextStyles.caption),
                ],
              ],
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(
    this.title, {
    super.key,
    this.action,
    this.subtitle,
    this.onTap,
    this.actionLabel = 'View all',
  });

  final String title;
  final String? subtitle;
  final Widget? action;
  final VoidCallback? onTap;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    final trailing =
        action ??
        (onTap == null
            ? null
            : TextButton(onPressed: onTap, child: Text(actionLabel)));
    final header = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.section),
              if (subtitle != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Text(subtitle!, style: AppTextStyles.caption),
                ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
    final padded = Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: header,
    );
    if (onTap == null || action != null) return padded;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: padded,
    );
  }
}

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.color = AppColors.accent,
    this.tint = AppColors.accentSoft,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color tint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(label, style: AppTextStyles.caption)),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(color: AppColors.line),
                ),
                child: Icon(icon, color: AppColors.ink2, size: 18),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(
                    fontFamily: AppFonts.outlier,
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    height: 1.1,
                    color: AppColors.ink,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              if (onTap != null)
                const Icon(
                  Icons.chevron_right,
                  size: 16,
                  color: AppColors.muted,
                ),
            ],
          ),
        ],
      ),
    );
    if (onTap == null) return card;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: card,
    );
  }
}

class ProgressLine extends StatelessWidget {
  const ProgressLine(
    this.value, {
    super.key,
    this.color = AppColors.info,
    this.height = 6,
  });

  final num value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(2),
    child: LinearProgressIndicator(
      value: (value.clamp(0, 100) / 100).toDouble(),
      minHeight: height,
      backgroundColor: AppColors.neutralSoft,
      color: color,
    ),
  );
}

class StatusChip extends StatelessWidget {
  const StatusChip(
    this.label, {
    super.key,
    this.color = AppColors.neutral,
    this.tint = AppColors.neutralSoft,
  });

  final String label;
  final Color color;
  final Color tint;

  factory StatusChip.status(String? status) {
    switch (status?.toUpperCase()) {
      case 'PRESENT':
      case 'ACTIVE':
      case 'SUBMITTED':
      case 'APPROVED':
      case 'COMPLETED':
      case 'PUBLISHED':
        return StatusChip(
          status!,
          color: AppColors.positive,
          tint: AppColors.positiveSoft,
        );
      case 'LATE':
      case 'PENDING':
      case 'SUSPENDED':
      case 'LEAVE':
        return StatusChip(
          status!,
          color: AppColors.caution,
          tint: AppColors.cautionSoft,
        );
      case 'ABSENT':
      case 'INACTIVE':
      case 'REJECTED':
        return StatusChip(
          status!,
          color: AppColors.negative,
          tint: AppColors.negativeSoft,
        );
      default:
        return const StatusChip(
          'Not set',
          color: AppColors.neutral,
          tint: AppColors.neutralSoft,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: AppColors.line),
      ),
      child: Text(
        label.isEmpty
            ? 'Not set'
            : label[0].toUpperCase() + label.substring(1).toLowerCase(),
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class Avatar extends StatelessWidget {
  const Avatar(this.name, {super.key, this.imageUrl, this.radius = 21});

  final String name;
  final String? imageUrl;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final image = imageUrl;
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.neutralSoft,
      backgroundImage: (image != null && image.isNotEmpty)
          ? NetworkImage(image)
          : null,
      child: (image != null && image.isNotEmpty)
          ? null
          : Text(
              Fmt.initials(name),
              style: const TextStyle(
                color: AppColors.ink2,
                fontWeight: FontWeight.w600,
              ),
            ),
    );
  }
}

class InfoRow extends StatelessWidget {
  const InfoRow(this.label, this.value, {super.key});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(label, style: AppTextStyles.caption),
          ),
          Expanded(
            child: Text(
              value ?? 'Not set',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: busy ? null : onPressed,
      child: busy
          ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.accentInk,
              ),
            )
          : Text(label),
    );
  }
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.message = 'Loading…'});

  final String message;

  @override
  Widget build(BuildContext context) =>
      InlineLoader(message: message, centered: true);
}

class InlineLoader extends StatelessWidget {
  const InlineLoader({
    super.key,
    this.message = 'Loading…',
    this.centered = false,
  });

  final String message;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 18,
          width: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.accent,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(message, style: AppTextStyles.caption),
      ],
    );
    if (!centered) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: content,
      );
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: content,
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView(
    this.message, {
    super.key,
    this.onRetry,
    this.compact = false,
    this.title = 'Could not load this section',
  });

  final Object? message;
  final VoidCallback? onRetry;
  final bool compact;
  final String title;

  @override
  Widget build(BuildContext context) {
    final padding = compact ? AppSpacing.md : AppSpacing.lg;
    return Center(
      child: Padding(
        padding: EdgeInsets.all(padding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: compact ? 24 : 32,
              color: AppColors.negative,
            ),
            SizedBox(height: compact ? 8 : 12),
            if (!compact)
              Text(
                title,
                style: AppTextStyles.section,
                textAlign: TextAlign.center,
              ),
            if (!compact) const SizedBox(height: AppSpacing.xs),
            Text(
              friendlyError(message),
              textAlign: TextAlign.center,
              style: compact ? AppTextStyles.caption : AppTextStyles.body,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: AppSpacing.md),
              OutlinedButton(
                onPressed: onRetry,
                child: const Text('Try again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class EmptyView extends StatelessWidget {
  const EmptyView(
    this.title, {
    super.key,
    this.message,
    this.icon = Icons.inbox_outlined,
    this.action,
    this.compact = false,
  });

  final String title;
  final String? message;
  final IconData icon;
  final Widget? action;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.muted),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyles.body),
                  if (message != null)
                    Text(message!, style: AppTextStyles.caption),
                ],
              ),
            ),
            ?action,
          ],
        ),
      );
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.neutralSoft,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.line),
              ),
              child: Icon(icon, size: 26, color: AppColors.muted),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(title, style: AppTextStyles.section),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: AppTextStyles.caption,
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: AppSpacing.lg),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

class ClassSlotCard extends StatelessWidget {
  const ClassSlotCard({
    super.key,
    required this.label,
    required this.slot,
    this.onTap,
  });

  final String label;
  final ClassSlot slot;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Container(
              width: 52,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                children: [
                  Text(
                    label == "Today's class" ? 'TODAY' : 'NEXT',
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    slot.displayTime,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    slot.batchName,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    [
                      slot.courseTitle,
                      slot.batchCode.isNotEmpty
                          ? slot.batchCode
                          : slot.day ?? '',
                    ].where((part) => part.isNotEmpty).join(' · '),
                    style: AppTextStyles.caption,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    [
                      '${slot.studentCount} students',
                      if (slot.mentorName != null &&
                          slot.mentorName!.isNotEmpty)
                        slot.mentorName!,
                      if (slot.date != null) slot.date!,
                    ].join(' · '),
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (onTap == null) return card;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: card,
    );
  }
}
