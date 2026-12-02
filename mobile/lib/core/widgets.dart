import 'package:flutter/material.dart';

import '../models/models.dart';
import 'feedback.dart';
import 'format.dart';
import 'motion.dart';
import 'theme.dart';

/// Shared horizontal rhythm. Content is centred and capped so wide windows
/// still read like the mobile design.
class ScreenPadding extends StatelessWidget {
  const ScreenPadding({
    super.key,
    required this.child,
    this.horizontal = 20,
    this.maxWidth = 620,
  });

  final Widget child;
  final double horizontal;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        horizontal,
        AppSpacing.md,
        horizontal,
        AppSpacing.xl,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      ),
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
    this.offset = 10,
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

/// A white surface with the reference's soft blush shadow.
class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.gradient,
    this.color = AppColors.surface,
    this.borderColor = AppColors.line,
    this.radius = AppRadius.xl,
    this.shadow = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final List<Color>? gradient;
  final Color color;
  final Color borderColor;
  final double radius;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? color : null,
        gradient: gradient == null
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradient!,
              ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor),
        boxShadow: shadow ? AppShadows.soft : null,
      ),
      child: child,
    );
    if (onTap == null) return card;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: card,
      ),
    );
  }
}

/// Small tinted square behind an icon, used across cards and lists.
class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    this.icon,
    this.iconWidget,
    this.color = AppColors.accent,
    this.tint = AppColors.accentSoft,
    this.size = 40,
    this.radius = AppRadius.md,
    this.iconSize = 20,
  });

  final IconData? icon;
  final Widget? iconWidget;
  final Color color;
  final Color tint;
  final double size;
  final double radius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: iconWidget ?? Icon(icon, color: color, size: iconSize),
    );
  }
}

/// One hero block per page: eyebrow pill, title and a single supporting line.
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
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Text(
                      eyebrow!.toUpperCase(),
                      style: AppTextStyles.micro.copyWith(
                        color: AppColors.accentDark,
                        letterSpacing: 0.9,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Text(title, style: AppTextStyles.heading),
                if (subtitle != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    subtitle!,
                    style: AppTextStyles.caption.copyWith(fontSize: 12.5),
                  ),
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
            : InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        actionLabel,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 10,
                        color: AppColors.accent,
                      ),
                    ],
                  ),
                ),
              ));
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
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(subtitle!, style: AppTextStyles.caption),
                ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
    final padded = Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: header,
    );
    if (onTap == null || action != null) return padded;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: padded,
    );
  }
}

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.iconWidget,
    this.color = AppColors.accent,
    this.tint = AppColors.accentSoft,
    this.hint,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData? icon;
  final Widget? iconWidget;
  final Color color;
  final Color tint;
  final String? hint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: AppTextStyles.number.copyWith(fontSize: 30),
                  ),
                ),
              ),
              IconBadge(
                icon: icon,
                iconWidget: iconWidget,
                color: color,
                tint: tint,
                size: 34,
              ),
            ],
          ),
          const Spacer(),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.caption.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 11.5,
              height: 1.3,
            ),
          ),
          if (hint != null) ...[
            const SizedBox(height: 2),
            Text(
              hint!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(
                fontSize: 10.5,
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class ProgressLine extends StatelessWidget {
  const ProgressLine(
    this.value, {
    super.key,
    this.color = AppColors.accent,
    this.height = 8,
    this.track,
  });

  final num value;
  final Color color;
  final double height;
  final Color? track;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppRadius.pill),
    child: LinearProgressIndicator(
      value: (value.clamp(0, 100) / 100).toDouble(),
      minHeight: height,
      backgroundColor: track ?? AppColors.accentSoft,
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
      case 'PAID':
        return StatusChip(
          status!,
          color: AppColors.positive,
          tint: AppColors.positiveSoft,
        );
      case 'LATE':
      case 'PENDING':
      case 'SUSPENDED':
      case 'ON_HOLD':
      case 'LEAVE':
      case 'PARTIAL':
        return StatusChip(
          status!,
          color: AppColors.caution,
          tint: AppColors.cautionSoft,
        );
      case 'ABSENT':
      case 'INACTIVE':
      case 'DISCONTINUED':
      case 'REJECTED':
      case 'UNPAID':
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label.isEmpty
            ? 'Not set'
            : label[0].toUpperCase() + label.substring(1).toLowerCase(),
        style: TextStyle(
          fontFamily: AppFonts.display,
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.1,
        ),
      ),
    );
  }
}

class Avatar extends StatelessWidget {
  const Avatar(
    this.name, {
    super.key,
    this.imageUrl,
    this.radius = 21,
    this.ring = false,
  });

  final String name;
  final String? imageUrl;
  final double radius;
  final bool ring;

  @override
  Widget build(BuildContext context) {
    final image = imageUrl;
    final circle = CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.accentSoft,
      backgroundImage: (image != null && image.isNotEmpty)
          ? NetworkImage(image)
          : null,
      child: (image != null && image.isNotEmpty)
          ? null
          : Text(
              Fmt.initials(name),
              style: TextStyle(
                fontFamily: AppFonts.display,
                color: AppColors.accentDark,
                fontWeight: FontWeight.w800,
                fontSize: radius * 0.72,
              ),
            ),
    );
    if (!ring) return circle;
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
        boxShadow: AppShadows.soft,
      ),
      child: circle,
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
      padding: const EdgeInsets.symmetric(vertical: 8),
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
              style: AppTextStyles.bodyStrong.copyWith(fontSize: 13),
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
    this.icon,
    this.iconWidget,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final IconData? icon;
  final Widget? iconWidget;

  @override
  Widget build(BuildContext context) {
    final child = busy
        ? const SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.accentInk,
            ),
          )
        : Text(label);
    final leading = iconWidget ?? (icon != null ? Icon(icon, size: 18) : null);
    if (leading == null || busy) {
      return FilledButton(onPressed: busy ? null : onPressed, child: child);
    }
    return FilledButton.icon(
      onPressed: busy ? null : onPressed,
      icon: leading,
      label: Text(label),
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
        const SizedBox(
          height: 18,
          width: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2.2,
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
            IconBadge(
              icon: Icons.cloud_off_rounded,
              color: AppColors.negative,
              tint: AppColors.negativeSoft,
              size: compact ? 34 : 52,
              iconSize: compact ? 18 : 26,
              radius: AppRadius.lg,
            ),
            SizedBox(height: compact ? 8 : 14),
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
              SizedBox(
                width: 150,
                child: OutlinedButton(
                  onPressed: onRetry,
                  child: const Text('Try again'),
                ),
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
    this.iconWidget,
    this.action,
    this.compact = false,
  });

  final String title;
  final String? message;
  final IconData icon;
  final Widget? iconWidget;
  final Widget? action;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            IconBadge(
              icon: icon,
              iconWidget: iconWidget,
              color: AppColors.accent,
              tint: AppColors.accentSoft,
              size: 34,
              iconSize: 17,
            ),
            const SizedBox(width: AppSpacing.sm + 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyles.bodyStrong),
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
            IconBadge(
              icon: icon,
              iconWidget: iconWidget,
              color: AppColors.accent,
              tint: AppColors.accentSoft,
              size: 64,
              iconSize: 28,
              radius: AppRadius.lg,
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
    final content = Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 56,
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              color: AppColors.accentSoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Column(
              children: [
                Text(
                  label.toLowerCase().contains('today') ? 'TODAY' : 'NEXT',
                  style: AppTextStyles.micro.copyWith(
                    fontSize: 9,
                    color: AppColors.accentDark,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  slot.displayTime,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: AppFonts.display,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyStrong.copyWith(fontSize: 15),
                ),
                const SizedBox(height: 3),
                Text(
                  [
                    slot.courseTitle,
                    slot.batchCode.isNotEmpty ? slot.batchCode : slot.day ?? '',
                  ].where((part) => part.isNotEmpty).join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption,
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    '${slot.studentCount} students',
                    if (slot.mentorName != null && slot.mentorName!.isNotEmpty)
                      slot.mentorName!,
                    if (slot.date != null) slot.date!,
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 6),
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: AppColors.muted,
            ),
          ],
        ],
      ),
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: content,
      ),
    );
  }
}

/// A compact action tile in the reference's quick-actions row.
class QuickActionTile extends StatelessWidget {
  const QuickActionTile({
    super.key,
    required this.label,
    this.icon,
    this.iconWidget,
    required this.onTap,
    this.color = AppColors.accent,
    this.tint = AppColors.accentSoft,
  });

  final String label;
  final IconData? icon;
  final Widget? iconWidget;
  final VoidCallback onTap;
  final Color color;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: AppColors.surface, width: 2),
            ),
            child: iconWidget ?? Icon(icon, color: color, size: 23),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.ink2,
              fontWeight: FontWeight.w600,
              fontSize: 11,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}

/// Label + value pair used inside summary cards.
class MiniStat extends StatelessWidget {
  const MiniStat(
    this.label,
    this.value, {
    super.key,
    this.color = AppColors.ink,
    this.hint,
  });

  final String label;
  final String value;
  final Color color;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: AppTextStyles.caption.copyWith(fontSize: 11)),
        const SizedBox(height: 3),
        Text(
          value,
          style: AppTextStyles.bodyStrong.copyWith(fontSize: 16, color: color),
        ),
        if (hint != null)
          Text(hint!, style: AppTextStyles.caption.copyWith(fontSize: 10.5)),
      ],
    );
  }
}

/// Small uppercase pill used for legends and metadata.
class PillTag extends StatelessWidget {
  const PillTag(
    this.label, {
    super.key,
    this.color = AppColors.accent,
    this.tint = AppColors.accentSoft,
    this.icon,
    this.iconWidget,
  });

  final String label;
  final Color color;
  final Color tint;
  final IconData? icon;
  final Widget? iconWidget;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (iconWidget != null || icon != null) ...[
            iconWidget ?? Icon(icon, size: 13, color: color),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: AppFonts.display,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// A soft blush gradient wash behind app content.
class BlushBackground extends StatelessWidget {
  const BlushBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.backgroundTop,
            AppColors.background,
            AppColors.background,
          ],
          stops: [0, 0.28, 1],
        ),
      ),
      child: child,
    );
  }
}
