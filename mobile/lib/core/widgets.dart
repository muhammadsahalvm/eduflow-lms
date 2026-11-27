import 'package:flutter/material.dart';

import 'brand.dart';
import 'format.dart';
import 'theme.dart';

class ScreenPadding extends StatelessWidget {
  const ScreenPadding({super.key, required this.child, this.horizontal = 16});

  final Widget child;
  final double horizontal;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, 32),
      child: child,
    );
  }
}

/// A small, one-shot entrance used on first paint. It respects the OS
/// "reduce motion" setting and never re-runs on data refresh.
class Entrance extends StatefulWidget {
  const Entrance({
    super.key,
    required this.child,
    this.delay = 0,
    this.duration = const Duration(milliseconds: 420),
    this.offset = 8,
  });

  final Widget child;
  final int delay;
  final Duration duration;
  final double offset;

  @override
  State<Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<Entrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    final total = Duration(milliseconds: widget.delay) + widget.duration;
    _controller = AnimationController(vsync: this, duration: total);
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Interval(
        total.inMilliseconds == 0 ? 0 : widget.delay / total.inMilliseconds,
        1,
        curve: Curves.easeOutCubic,
      ),
    );
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) => Opacity(
        opacity: _animation.value,
        child: Transform.translate(
          offset: Offset(0, (1 - _animation.value) * widget.offset),
          child: child,
        ),
      ),
      child: widget.child,
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.subtitle});

  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      subtitle!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          ?action,
        ],
      ),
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.paper2,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ),
              Icon(icon, color: color, size: 16),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontFamily: AppFonts.outlier,
              fontSize: 22,
              fontWeight: FontWeight.w500,
              height: 1.1,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 8),
          Container(width: 28, height: 2, color: tint),
        ],
      ),
    );
    if (onTap == null) return card;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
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
  Widget build(BuildContext context) {
    final target = (value.clamp(0, 100) / 100).toDouble();
    ClipRRect bar(double progress) => ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: LinearProgressIndicator(
        value: progress,
        minHeight: height,
        backgroundColor: AppColors.paper3,
        color: color,
      ),
    );

    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return bar(target);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: target),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      builder: (context, progress, _) => bar(progress),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip(
    this.label, {
    super.key,
    this.color = AppColors.accent,
    this.tint = AppColors.accentSoft,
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
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.line),
      ),
      child: Text(
        label.isEmpty
            ? 'Not set'
            : label[0].toUpperCase() + label.substring(1).toLowerCase(),
        style: TextStyle(
          color: color,
          fontSize: 11,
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
                color: AppColors.neutral,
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
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ),
          Expanded(
            child: Text(
              value ?? 'Not set',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.message = 'Loading…'});

  final String message;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const BrandMark(height: 22),
          const SizedBox(height: 16),
          SizedBox(
            width: 120,
            child: reduced
                ? Container(height: 2, color: AppColors.paper3)
                : LinearProgressIndicator(
                    minHeight: 2,
                    backgroundColor: AppColors.paper3,
                    color: AppColors.accent,
                  ),
          ),
          const SizedBox(height: 12),
          Text(message, style: const TextStyle(color: AppColors.muted)),
        ],
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView(this.message, {super.key, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.wifi_off_outlined,
            size: 32,
            color: AppColors.negative,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ],
      ),
    ),
  );
}

class EmptyView extends StatelessWidget {
  const EmptyView(
    this.title, {
    super.key,
    this.message,
    this.icon = Icons.inbox_outlined,
    this.action,
  });

  final String title;
  final String? message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 32, color: AppColors.muted),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
          ),
          if (message != null) ...[
            const SizedBox(height: 6),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    ),
  );
}
