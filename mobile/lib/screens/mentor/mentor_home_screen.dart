import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/lucide.dart';
import '../../core/navigation.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/mentor_repository.dart';

class MentorHomeScreen extends StatefulWidget {
  const MentorHomeScreen({
    super.key,
    required this.user,
    required this.repo,
    this.onNavigate,
    this.onOpenBatches,
    this.onOpenBatch,
    this.onOpenAssignment,
    this.onNewAssignment,
  });

  final AuthUser user;
  final MentorRepository repo;
  final void Function(AppSection)? onNavigate;
  final VoidCallback? onOpenBatches;
  final void Function(String batchId)? onOpenBatch;
  final void Function(Assignment assignment)? onOpenAssignment;
  final VoidCallback? onNewAssignment;

  @override
  State<MentorHomeScreen> createState() => _MentorHomeScreenState();
}

class _MentorHomeScreenState extends State<MentorHomeScreen> {
  Future<MentorDashboard>? _future;

  @override
  void initState() {
    super.initState();
    _future = widget.repo.dashboard();
  }

  void _reload() => setState(() {
    _future = widget.repo.dashboard();
  });

  void _go(AppSection section) => widget.onNavigate?.call(section);

  Future<void> _refresh() async {
    final future = widget.repo.dashboard();
    setState(() {
      _future = future;
    });
    try {
      await future;
    } on Object {
      // FutureBuilder renders the error; the refresh gesture is complete.
    }
  }

  void _openBatch(String batchId) => widget.onOpenBatch?.call(batchId);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<MentorDashboard>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView(message: 'Preparing your hub…');
        }
        if (snapshot.hasError) {
          return ErrorView(snapshot.error, onRetry: _reload);
        }
        final data = snapshot.data!;
        final assignments = data.assignments.take(3).toList();
        final announcements = data.announcements.take(2).toList();
        final sessions = [
          ...data.todayClasses,
          if (data.nextBatch != null) data.nextBatch!,
        ];
        final completion = data.progress.isEmpty
            ? 0
            : (data.progress.fold<int>(0, (sum, item) => sum + item.percent) /
                      data.progress.length)
                  .round();
        final studentCount = data.stats['totalStudents'] ?? 0;
        final batchCount = data.stats['batches'] ?? 0;
        final pendingReviews = data.stats['pendingReviews'] ?? 0;
        final todayAttendance = data.stats['todayAttendanceMarked'] ?? 0;

        return RefreshIndicator(
          color: AppColors.accent,
          backgroundColor: AppColors.surface,
          onRefresh: _refresh,
          child: ScreenPadding(
            child: ListView(
              children: [
                Entrance(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome, ${widget.user.firstName}',
                          style: AppTextStyles.display,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Guide. Mentor. Empower.',
                          style: AppTextStyles.caption.copyWith(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
                Entrance(
                  delay: 60,
                  child: SoftCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _MentorMetric(
                                '$studentCount',
                                'My students',
                                iconWidget: const AppAnimatedIcon(
                                  AppIcons.users,
                                  size: 17,
                                  color: AppColors.accent,
                                  trigger: AnimationTrigger.manual,
                                ),
                                color: AppColors.accent,
                                tint: AppColors.accentSoft,
                              ),
                            ),
                            const _MetricDivider(),
                            Expanded(
                              child: _MentorMetric(
                                '$batchCount',
                                'Batches',
                                iconWidget: const AppAnimatedIcon(
                                  AppIcons.layers,
                                  size: 17,
                                  color: AppColors.chartBlue,
                                  trigger: AnimationTrigger.manual,
                                ),
                                color: AppColors.chartBlue,
                                tint: AppColors.infoSoft,
                              ),
                            ),
                            const _MetricDivider(),
                            Expanded(
                              child: _MentorMetric(
                                '$completion%',
                                'Completion',
                                iconWidget: const AppAnimatedIcon(
                                  AppIcons.chart,
                                  size: 17,
                                  color: AppColors.chartMint,
                                  trigger: AnimationTrigger.manual,
                                ),
                                color: AppColors.chartMint,
                                tint: AppColors.positiveSoft,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Divider(height: 1),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Batch progress',
                                style: AppTextStyles.section,
                              ),
                            ),
                            _MiniPill(
                              label: 'See all',
                              onTap: () {
                                final callback = widget.onOpenBatches;
                                if (callback != null) {
                                  callback();
                                } else {
                                  _go(AppSection.batches);
                                }
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        if (data.progress.isEmpty)
                          const EmptyView(
                            'No batches assigned',
                            message: 'Your batches will appear here.',
                            iconWidget: AppAnimatedIcon(
                              AppIcons.layers,
                              size: 17,
                              color: AppColors.accent,
                              trigger: AnimationTrigger.manual,
                            ),
                            compact: true,
                          )
                        else
                          for (
                            var i = 0;
                            i < data.progress.length && i < 3;
                            i++
                          )
                            _BatchProgressRow(
                              progress: data.progress[i],
                              onTap: () {
                                final matches = data.batches.where(
                                  (item) => item.name == data.progress[i].title,
                                );
                                if (matches.isNotEmpty) {
                                  _openBatch(matches.first.id);
                                } else {
                                  widget.onOpenBatches?.call();
                                }
                              },
                            ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Entrance(
                  delay: 100,
                  child: Row(
                    children: [
                      Expanded(
                        child: _ActionPill(
                          label: 'Mark attendance',
                          value: '$todayAttendance today',
                          iconWidget: const AppAnimatedIcon(
                            AppIcons.calendar,
                            size: 18,
                            color: AppColors.chartBlue,
                            trigger: AnimationTrigger.manual,
                          ),
                          color: AppColors.chartBlue,
                          tint: AppColors.infoSoft,
                          onTap: () => _go(AppSection.attendance),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ActionPill(
                          label: 'Review tasks',
                          value: '$pendingReviews pending',
                          iconWidget: const AppAnimatedIcon(
                            AppIcons.tasks,
                            size: 18,
                            color: AppColors.chartOrange,
                            trigger: AnimationTrigger.manual,
                          ),
                          color: AppColors.chartOrange,
                          tint: AppColors.cautionSoft,
                          onTap: () => _go(AppSection.tasks),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SectionHeader(
                  'Upcoming activities',
                  onTap: widget.onOpenBatches,
                  actionLabel: 'View batches',
                ),
                SoftCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: sessions.isEmpty
                      ? const EmptyView(
                          'No sessions today',
                          message: 'Scheduled classes will appear here.',
                          iconWidget: AppAnimatedIcon(
                            AppIcons.calendar,
                            size: 17,
                            color: AppColors.accent,
                            trigger: AnimationTrigger.manual,
                          ),
                          compact: true,
                        )
                      : Column(
                          children: [
                            for (var i = 0; i < sessions.length; i++) ...[
                              if (i > 0) const Divider(height: 1),
                              _SessionRow(
                                slot: sessions[i],
                                onTap: () => _openBatch(sessions[i].batchId),
                              ),
                            ],
                          ],
                        ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Entrance(
                  delay: 140,
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppColors.accent, AppColors.accent2],
                      ),
                      borderRadius: BorderRadius.circular(AppRadius.hero),
                      boxShadow: AppShadows.lifted,
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          right: -30,
                          top: -40,
                          child: Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.favorite_outline_rounded,
                              color: Colors.white,
                              size: 26,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Support your students\nin achieving their goals.',
                              style: AppTextStyles.title.copyWith(
                                color: Colors.white,
                                fontSize: 20,
                                height: 1.25,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'A small nudge today can change their tomorrow.',
                              style: AppTextStyles.caption.copyWith(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 14),
                            _WhitePillButton(
                              label: 'New assignment',
                              onTap:
                                  widget.onNewAssignment ??
                                  () => _go(AppSection.tasks),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SectionHeader(
                  'Upcoming assignments',
                  action: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.onNewAssignment != null)
                        _MiniPill(
                          label: 'New',
                          icon: Icons.add_rounded,
                          onTap: widget.onNewAssignment!,
                        ),
                      _MiniPill(
                        label: 'View all',
                        onTap: () => _go(AppSection.tasks),
                      ),
                    ],
                  ),
                ),
                SoftCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: assignments.isEmpty
                      ? const EmptyView(
                          'Nothing due soon',
                          message: 'Publish an assignment when you are ready.',
                          icon: Icons.assignment_outlined,
                          compact: true,
                        )
                      : Column(
                          children: [
                            for (var i = 0; i < assignments.length; i++) ...[
                              if (i > 0) const Divider(height: 1),
                              ListTile(
                                onTap: () => widget.onOpenAssignment?.call(
                                  assignments[i],
                                ),
                                leading: const IconBadge(
                                  icon: Icons.assignment_outlined,
                                  color: AppColors.chartBlue,
                                  tint: AppColors.infoSoft,
                                  size: 38,
                                ),
                                title: Text(
                                  assignments[i].title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.bodyStrong.copyWith(
                                    fontSize: 13.5,
                                  ),
                                ),
                                subtitle: Text(
                                  '${assignments[i].batchName ?? ''} · due ${Fmt.date(assignments[i].dueDate)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.caption.copyWith(
                                    fontSize: 11.5,
                                  ),
                                ),
                                trailing: PillTag(
                                  '${assignments[i].submissionCount ?? 0} submitted',
                                  color: AppColors.chartPurple,
                                  tint: const Color(0xFFF3E9FE),
                                ),
                                dense: true,
                              ),
                            ],
                          ],
                        ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SectionHeader(
                  'Announcements',
                  onTap: () => _go(AppSection.tasks),
                  actionLabel: 'View all',
                ),
                SoftCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: announcements.isEmpty
                      ? const EmptyView(
                          'No announcements',
                          icon: Icons.campaign_outlined,
                          compact: true,
                        )
                      : Column(
                          children: [
                            for (var i = 0; i < announcements.length; i++) ...[
                              if (i > 0) const Divider(height: 1),
                              ListTile(
                                leading: const IconBadge(
                                  icon: Icons.campaign_outlined,
                                  color: AppColors.accent,
                                  tint: AppColors.accentSoft,
                                  size: 38,
                                ),
                                title: Text(
                                  announcements[i].title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.bodyStrong.copyWith(
                                    fontSize: 13.5,
                                  ),
                                ),
                                subtitle: Text(
                                  announcements[i].content,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.caption.copyWith(
                                    fontSize: 11.5,
                                  ),
                                ),
                                dense: true,
                              ),
                            ],
                          ],
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MentorMetric extends StatelessWidget {
  const _MentorMetric(
    this.value,
    this.label, {
    this.iconWidget,
    required this.color,
    required this.tint,
  });

  final String value;
  final String label;
  final Widget? iconWidget;
  final Color color;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        IconBadge(iconWidget: iconWidget, color: color, tint: tint, size: 32),
        const SizedBox(height: 8),
        Text(value, style: AppTextStyles.number.copyWith(fontSize: 24)),
        const SizedBox(height: 1),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.caption.copyWith(fontSize: 10.5),
        ),
      ],
    );
  }
}

class _MetricDivider extends StatelessWidget {
  const _MetricDivider();

  @override
  Widget build(BuildContext context) => Container(
    width: 1,
    height: 56,
    color: AppColors.line,
    margin: const EdgeInsets.symmetric(horizontal: 9),
  );
}

class _BatchProgressRow extends StatelessWidget {
  const _BatchProgressRow({required this.progress, required this.onTap});

  final CourseProgress progress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              alignment: Alignment.center,
              child: Text(
                Fmt.initials(progress.title),
                style: AppTextStyles.bodyStrong.copyWith(
                  fontSize: 12,
                  color: AppColors.ink2,
                ),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          progress.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodyStrong.copyWith(
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Text(
                        '${progress.percent}%',
                        style: AppTextStyles.bodyStrong.copyWith(
                          fontSize: 11.5,
                          color: AppColors.accent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ProgressLine(progress.percent, height: 6),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: AppColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.label,
    required this.value,
    this.iconWidget,
    required this.color,
    required this.tint,
    required this.onTap,
  });

  final String label;
  final String value;
  final Widget? iconWidget;
  final Color color;
  final Color tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      padding: const EdgeInsets.all(13),
      onTap: onTap,
      child: Row(
        children: [
          IconBadge(iconWidget: iconWidget, color: color, tint: tint, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyStrong.copyWith(fontSize: 12),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniPill extends StatelessWidget {
  const _MiniPill({required this.label, required this.onTap, this.icon});

  final String label;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: Container(
        margin: const EdgeInsets.only(left: 6),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.accentSoft,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 13, color: AppColors.accent),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: const TextStyle(
                fontFamily: AppFonts.display,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: AppColors.accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WhitePillButton extends StatelessWidget {
  const _WhitePillButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontFamily: AppFonts.display,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.arrow_forward_rounded,
              size: 15,
              color: AppColors.accent,
            ),
          ],
        ),
      ),
    );
  }
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({required this.slot, required this.onTap});

  final ClassSlot slot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final parsed = Fmt.parseDate(slot.date ?? slot.occursAt);
    final day = parsed == null ? (slot.day ?? '—') : '${parsed.day}';
    final month = parsed == null
        ? ''
        : Fmt.date(parsed, pattern: 'MMM').toUpperCase();

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      leading: Container(
        width: 50,
        height: 52,
        decoration: BoxDecoration(
          color: AppColors.accentSoft,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              day,
              style: AppTextStyles.bodyStrong.copyWith(
                fontSize: 17,
                color: AppColors.accentDark,
                height: 1.05,
              ),
            ),
            if (month.isNotEmpty)
              Text(
                month,
                style: AppTextStyles.micro.copyWith(
                  fontSize: 9,
                  color: AppColors.accent,
                ),
              ),
          ],
        ),
      ),
      title: Text(
        slot.courseTitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.bodyStrong.copyWith(fontSize: 13.5),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(
          '${slot.batchName} · ${slot.displayTime}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.caption.copyWith(fontSize: 11.5),
        ),
      ),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.accent,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: const Text(
          'View',
          style: TextStyle(
            fontFamily: AppFonts.display,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
