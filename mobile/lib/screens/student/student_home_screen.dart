import 'package:flutter/material.dart';

import '../../core/feedback.dart';
import '../../core/format.dart';
import '../../core/lucide.dart';
import '../../core/motion.dart';
import '../../core/navigation.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/student_repository.dart';
import '../shared/course_showcase_card.dart';
import 'student_course_detail_screen.dart';
import 'student_course_preview_screen.dart';

class StudentHomeScreen extends StatefulWidget {
  const StudentHomeScreen({
    super.key,
    required this.user,
    required this.repo,
    this.onNavigate,
    this.onOpenNotifications,
    this.notificationVersion = 0,
  });

  final AuthUser user;
  final StudentRepository repo;
  final void Function(AppSection)? onNavigate;
  final VoidCallback? onOpenNotifications;
  final int notificationVersion;

  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen> {
  Future<StudentDashboard>? _dashboard;
  Future<List<Notice>>? _notifications;
  Future<List<Course>>? _featuredCourses;
  final Set<String> _interestedCourses = <String>{};
  bool _markingAll = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void didUpdateWidget(StudentHomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.notificationVersion != widget.notificationVersion) _reload();
  }

  void _navigate(AppSection section) => widget.onNavigate?.call(section);

  void _reload() {
    setState(() {
      _dashboard = widget.repo.dashboard();
      _notifications = widget.repo.notifications();
      _featuredCourses = widget.repo.exploreCourses();
    });
  }

  Future<void> _refresh() async {
    final dashboard = widget.repo.dashboard();
    final notifications = widget.repo.notifications();
    final featured = widget.repo.exploreCourses();
    setState(() {
      _dashboard = dashboard;
      _notifications = notifications;
      _featuredCourses = featured;
    });
    try {
      await Future.wait<Object>([dashboard, notifications, featured]);
    } on Object {
      // The builders render their own errors; the gesture is complete.
    }
  }

  Future<void> _openCourse(Course course) async {
    if (course.isEnrolled) {
      await Navigator.of(context).push(
        AppPageRoute(
          child: StudentCourseDetailScreen(
            repo: widget.repo,
            courseId: course.id,
          ),
        ),
      );
    } else {
      await Navigator.of(context).push(
        AppPageRoute(
          child: StudentCoursePreviewScreen(
            repo: widget.repo,
            courseId: course.id,
            initialCourse: course,
          ),
        ),
      );
    }
    if (mounted) _reload();
  }

  Future<void> _expressInterest(Course course) async {
    try {
      final result = await widget.repo.expressCourseInterest(course.id);
      if (!mounted) return;
      setState(() => _interestedCourses.add(course.id));
      AppFeedback.success(
        context,
        result.message ?? 'Your interest has been sent to the admin.',
      );
    } on Object catch (error) {
      if (mounted) AppFeedback.error(context, error);
    }
  }

  Future<void> _markAllRead() async {
    if (_markingAll || !mounted) return;
    setState(() => _markingAll = true);
    try {
      await widget.repo.markAllNotificationsRead();
      if (mounted) {
        _reload();
        AppFeedback.success(context, 'Notifications marked as read.');
      }
    } on Object catch (error) {
      if (mounted) AppFeedback.error(context, error);
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<StudentDashboard>(
      future: _dashboard,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView(message: 'Preparing your day…');
        }
        if (snapshot.hasError) {
          return ErrorView(snapshot.error, onRetry: _reload);
        }
        final data = snapshot.data!;
        final courses = data.courseProgress.take(3).toList();
        final assignments = data.assignments.take(3).toList();
        final marks = data.marks.take(2).toList();
        final notices = data.notices.take(2).toList();
        final sessions = [
          if (data.currentBatch != null) data.currentBatch!,
          if (data.nextBatch != null) data.nextBatch!,
        ];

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
                          'Hello, ${widget.user.firstName}',
                          style: AppTextStyles.display,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Keep learning, keep growing!',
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
                    borderColor: AppColors.line,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'YOUR BATCH',
                                    style: AppTextStyles.micro.copyWith(
                                      color: AppColors.accent,
                                      fontSize: 9.5,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    data.batchName ?? 'No batch yet',
                                    style: AppTextStyles.title,
                                  ),
                                  if (data.courseTitle != null) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      data.courseTitle!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.caption,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            IconBadge(
                              iconWidget: const AppAnimatedIcon(
                                AppIcons.book,
                                size: 24,
                                color: AppColors.accent,
                                trigger: AnimationTrigger.manual,
                              ),
                              color: AppColors.accent,
                              tint: AppColors.surface,
                              size: 46,
                              iconSize: 24,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _InlineMetric(
                                '${data.stats.courseProgress}%',
                                'Progress',
                                color: AppColors.accent,
                              ),
                            ),
                            const _MetricDivider(),
                            Expanded(
                              child: _InlineMetric(
                                '${data.stats.attendancePercent}%',
                                'Attendance',
                                color: AppColors.chartBlue,
                              ),
                            ),
                            const _MetricDivider(),
                            Expanded(
                              child: _InlineMetric(
                                '${data.stats.averageMarks}',
                                'Avg marks',
                                color: AppColors.chartMint,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: _PinkPillButton(
                            label: 'View details',
                            icon: Icons.arrow_forward_rounded,
                            onTap: () => _navigate(AppSection.courses),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SectionHeader(
                  'Featured courses',
                  subtitle: 'Preview what is available and show interest',
                  onTap: () => _navigate(AppSection.courses),
                ),
                const SizedBox(height: 12),
                Entrance(
                  delay: 120,
                  child: SizedBox(
                    height: 332,
                    child: FutureBuilder<List<Course>>(
                      future: _featuredCourses,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: AppColors.accent,
                            ),
                          );
                        }
                        if (snapshot.hasError) {
                          return SoftCard(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                const IconBadge(
                                  icon: Icons.wifi_off_rounded,
                                  color: AppColors.negative,
                                  tint: AppColors.negativeSoft,
                                ),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Text(
                                    'Could not load featured courses.',
                                    style: AppTextStyles.caption,
                                  ),
                                ),
                                TextButton(
                                  onPressed: _reload,
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          );
                        }

                        final courses = snapshot.data ?? const <Course>[];
                        final featured = courses.take(6).toList();
                        if (featured.isEmpty) {
                          return const EmptyView(
                            'No courses available yet',
                            message: 'New courses will appear here.',
                            icon: Icons.menu_book_outlined,
                            compact: true,
                          );
                        }

                        return ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: EdgeInsets.zero,
                          itemCount: featured.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(width: 12),
                          itemBuilder: (context, index) {
                            final course = featured[index];
                            return CourseShowcaseCard(
                              course: course,
                              width: 286,
                              compact: true,
                              interestSent: _interestedCourses.contains(
                                course.id,
                              ),
                              onTap: () => _openCourse(course),
                              onInterest: course.isEnrolled
                                  ? null
                                  : () => _expressInterest(course),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Entrance(
                  delay: 160,
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.hero),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          right: -34,
                          top: -46,
                          child: Container(
                            width: 130,
                            height: 130,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        Positioned(
                          right: 34,
                          bottom: -52,
                          child: Container(
                            width: 96,
                            height: 96,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                              ),
                              child: const Text(
                                'EDUFLOW',
                                style: TextStyle(
                                  fontFamily: AppFonts.display,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.2,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Building a journey from\ntalent to employment',
                              style: AppTextStyles.title.copyWith(
                                color: Colors.white,
                                fontSize: 20,
                                height: 1.25,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Small steps every day add up to big outcomes.',
                              style: AppTextStyles.caption.copyWith(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 14),
                            _WhitePillButton(
                              label: 'Explore courses',
                              onTap: () => _navigate(AppSection.courses),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SectionHeader(
                  'Upcoming sessions',
                  onTap: () => _navigate(AppSection.attendance),
                ),
                SoftCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: sessions.isEmpty
                      ? const EmptyView(
                          'No sessions scheduled',
                          message: 'Your next class will appear here.',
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
                                onTap: () => _navigate(AppSection.attendance),
                              ),
                            ],
                          ],
                        ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SectionHeader(
                  'Your courses',
                  onTap: data.courseProgress.length > 3
                      ? () => _navigate(AppSection.courses)
                      : null,
                ),
                SoftCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: courses.isEmpty
                      ? const EmptyView(
                          'No enrolled courses',
                          message: 'Ask an admin to assign you to a batch.',
                          iconWidget: AppAnimatedIcon(
                            AppIcons.book,
                            size: 17,
                            color: AppColors.accent,
                            trigger: AnimationTrigger.manual,
                          ),
                          compact: true,
                        )
                      : Column(
                          children: [
                            for (var i = 0; i < courses.length; i++) ...[
                              if (i > 0) const Divider(height: 1),
                              _CourseRow(
                                course: courses[i],
                                onTap: () => _navigate(AppSection.courses),
                              ),
                            ],
                          ],
                        ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SectionHeader(
                  'Coming up',
                  onTap: () => _navigate(AppSection.tasks),
                ),
                SoftCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: assignments.isEmpty
                      ? const EmptyView(
                          'Nothing due soon',
                          iconWidget: AppAnimatedIcon(
                            AppIcons.tasks,
                            size: 17,
                            color: AppColors.accent,
                            trigger: AnimationTrigger.manual,
                          ),
                          compact: true,
                        )
                      : Column(
                          children: [
                            for (var i = 0; i < assignments.length; i++) ...[
                              if (i > 0) const Divider(height: 1),
                              ListTile(
                                onTap: () => _navigate(AppSection.tasks),
                                leading: const IconBadge(
                                  iconWidget: AppAnimatedIcon(
                                    AppIcons.tasks,
                                    size: 18,
                                    color: AppColors.chartBlue,
                                    trigger: AnimationTrigger.manual,
                                  ),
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
                                  'Due ${Fmt.date(assignments[i].dueDate)}',
                                  style: AppTextStyles.caption.copyWith(
                                    fontSize: 11.5,
                                  ),
                                ),
                                trailing: StatusChip.status(
                                  assignments[i].mySubmission?.status,
                                ),
                                dense: true,
                              ),
                            ],
                          ],
                        ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SectionHeader(
                  'Latest marks',
                  onTap: data.marks.length > 2
                      ? () => _navigate(AppSection.tasks)
                      : null,
                ),
                SoftCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: marks.isEmpty
                      ? const EmptyView(
                          'No graded work yet',
                          icon: Icons.grade_outlined,
                          compact: true,
                        )
                      : Column(
                          children: [
                            for (var i = 0; i < marks.length; i++) ...[
                              if (i > 0) const Divider(height: 1),
                              ListTile(
                                leading: const IconBadge(
                                  icon: Icons.grade_outlined,
                                  color: AppColors.chartMint,
                                  tint: AppColors.positiveSoft,
                                  size: 38,
                                ),
                                title: Text(
                                  marks[i].assignmentTitle ?? 'Assignment',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.bodyStrong.copyWith(
                                    fontSize: 13.5,
                                  ),
                                ),
                                subtitle: Text(
                                  'Graded ${Fmt.date(marks[i].gradedAt)}',
                                  style: AppTextStyles.caption.copyWith(
                                    fontSize: 11.5,
                                  ),
                                ),
                                trailing: Text(
                                  '${marks[i].marks ?? 0}/${marks[i].maxMarks ?? 100}',
                                  style: AppTextStyles.bodyStrong.copyWith(
                                    fontSize: 13,
                                  ),
                                ),
                                dense: true,
                              ),
                            ],
                          ],
                        ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SectionHeader(
                  'Notices',
                  onTap: data.notices.length > 2
                      ? () => _navigate(AppSection.tasks)
                      : null,
                ),
                SoftCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: notices.isEmpty
                      ? const EmptyView(
                          'Nothing new',
                          icon: Icons.campaign_outlined,
                          compact: true,
                        )
                      : Column(
                          children: [
                            for (var i = 0; i < notices.length; i++) ...[
                              if (i > 0) const Divider(height: 1),
                              ListTile(
                                leading: const IconBadge(
                                  icon: Icons.campaign_outlined,
                                  color: AppColors.accent,
                                  tint: AppColors.accentSoft,
                                  size: 38,
                                ),
                                title: Text(
                                  notices[i].title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.bodyStrong.copyWith(
                                    fontSize: 13.5,
                                  ),
                                ),
                                subtitle: Text(
                                  notices[i].content,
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
                const SizedBox(height: AppSpacing.lg),
                SectionHeader(
                  'Notifications',
                  action: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_markingAll)
                        const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        _TextPill(label: 'Mark all read', onTap: _markAllRead),
                      if (widget.onOpenNotifications != null)
                        _TextPill(
                          label: 'Open',
                          onTap: widget.onOpenNotifications!,
                        ),
                    ],
                  ),
                ),
                SoftCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: _NotificationsPreview(
                    future: _notifications,
                    repo: widget.repo,
                    onChanged: _reload,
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

class _InlineMetric extends StatelessWidget {
  const _InlineMetric(this.value, this.label, {required this.color});

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: AppTextStyles.bodyStrong.copyWith(
            fontSize: 17,
            color: color,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 1),
        Text(label, style: AppTextStyles.caption.copyWith(fontSize: 10.5)),
      ],
    );
  }
}

class _MetricDivider extends StatelessWidget {
  const _MetricDivider();

  @override
  Widget build(BuildContext context) => Container(
    width: 1,
    height: 30,
    color: AppColors.line,
    margin: const EdgeInsets.symmetric(horizontal: 8),
  );
}

class _PinkPillButton extends StatelessWidget {
  const _PinkPillButton({
    required this.label,
    required this.onTap,
    required this.icon,
  });

  final String label;
  final VoidCallback onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.accent,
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
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 6),
            Icon(icon, size: 14, color: Colors.white),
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

class _TextPill extends StatelessWidget {
  const _TextPill({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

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
        child: Text(
          label,
          style: const TextStyle(
            fontFamily: AppFonts.display,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: AppColors.accent,
          ),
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

class _CourseRow extends StatelessWidget {
  const _CourseRow({required this.course, required this.onTap});

  final CourseProgress course;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const IconBadge(
                  iconWidget: AppAnimatedIcon(
                    AppIcons.book,
                    size: 17,
                    color: AppColors.chartPurple,
                    trigger: AnimationTrigger.manual,
                  ),
                  color: AppColors.chartPurple,
                  tint: Color(0xFFF3E9FE),
                  size: 36,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    course.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyStrong.copyWith(fontSize: 13.5),
                  ),
                ),
                Text(
                  '${course.percent}%',
                  style: AppTextStyles.bodyStrong.copyWith(
                    fontSize: 12.5,
                    color: AppColors.accent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            ProgressLine(course.percent, height: 6),
          ],
        ),
      ),
    );
  }
}

class _NotificationsPreview extends StatefulWidget {
  const _NotificationsPreview({
    required this.future,
    required this.repo,
    required this.onChanged,
  });

  final Future<List<Notice>>? future;
  final StudentRepository repo;
  final VoidCallback onChanged;

  @override
  State<_NotificationsPreview> createState() => _NotificationsPreviewState();
}

class _NotificationsPreviewState extends State<_NotificationsPreview> {
  final Set<String> _busyIds = <String>{};

  Future<void> _markRead(Notice notice) async {
    if (_busyIds.contains(notice.id) || !mounted) return;
    setState(() => _busyIds.add(notice.id));
    try {
      await widget.repo.markNotificationRead(notice.id);
      if (mounted) widget.onChanged();
    } on Object catch (error) {
      if (mounted) AppFeedback.error(context, error);
    } finally {
      if (mounted) setState(() => _busyIds.remove(notice.id));
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Notice>>(
    future: widget.future,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const InlineLoader(message: 'Checking notifications…');
      }
      if (snapshot.hasError) {
        return ErrorView(
          snapshot.error,
          compact: true,
          onRetry: widget.onChanged,
        );
      }
      final notices = (snapshot.data ?? const <Notice>[]).take(3).toList();
      if (notices.isEmpty) {
        return const EmptyView(
          'You are all caught up',
          iconWidget: AppAnimatedIcon(
            AppIcons.bell,
            size: 17,
            color: AppColors.accent,
            trigger: AnimationTrigger.manual,
          ),
          compact: true,
        );
      }
      return Column(
        children: [
          for (var i = 0; i < notices.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            ListTile(
              dense: true,
              leading: IconBadge(
                iconWidget: AppAnimatedIcon(
                  AppIcons.bell,
                  size: 17,
                  color: notices[i].isRead ? AppColors.muted : AppColors.accent,
                  trigger: AnimationTrigger.manual,
                ),
                color: notices[i].isRead ? AppColors.muted : AppColors.accent,
                tint: notices[i].isRead
                    ? AppColors.neutralSoft
                    : AppColors.accentSoft,
                size: 36,
              ),
              title: Text(
                notices[i].title,
                style: AppTextStyles.bodyStrong.copyWith(
                  fontSize: 13,
                  fontWeight: notices[i].isRead
                      ? FontWeight.w600
                      : FontWeight.w800,
                ),
              ),
              subtitle: Text(
                notices[i].content,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption.copyWith(fontSize: 11.5),
              ),
              trailing: _busyIds.contains(notices[i].id)
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : null,
              onTap: notices[i].isRead || _busyIds.contains(notices[i].id)
                  ? null
                  : () => _markRead(notices[i]),
            ),
          ],
        ],
      );
    },
  );
}
