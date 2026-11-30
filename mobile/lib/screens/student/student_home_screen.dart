import 'package:flutter/material.dart';

import '../../core/feedback.dart';
import '../../core/format.dart';
import '../../core/navigation.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/student_repository.dart';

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
    });
  }

  Future<void> _refresh() async {
    final dashboard = widget.repo.dashboard();
    final notifications = widget.repo.notifications();
    setState(() {
      _dashboard = dashboard;
      _notifications = notifications;
    });
    try {
      await dashboard;
      await notifications;
    } on Object {
      // The builders render their own errors; the gesture is complete.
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
        final courses = data.courseProgress.take(2).toList();
        final assignments = data.assignments.take(3).toList();
        final marks = data.marks.take(2).toList();
        final notices = data.notices.take(2).toList();

        return RefreshIndicator(
          color: AppColors.accent,
          backgroundColor: AppColors.surface,
          onRefresh: _refresh,
          child: ScreenPadding(
            child: ListView(
              children: [
                Entrance(
                  child: PageHero(
                    eyebrow: 'Student space',
                    title: 'Hello, ${widget.user.firstName}',
                    subtitle: data.batchName != null
                        ? '${data.batchName}, ${data.courseTitle ?? ''}'
                        : 'Welcome to your learning space.',
                  ),
                ),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.35,
                  children: [
                    StatCard(
                      label: 'Course progress',
                      value: '${data.stats.courseProgress}%',
                      icon: Icons.trending_up,
                      onTap: () => _navigate(AppSection.courses),
                    ),
                    StatCard(
                      label: 'Attendance',
                      value: '${data.stats.attendancePercent}%',
                      icon: Icons.fact_check_outlined,
                      onTap: () => _navigate(AppSection.attendance),
                    ),
                    StatCard(
                      label: 'Assignments due',
                      value: '${data.assignments.length}',
                      icon: Icons.assignment_outlined,
                      onTap: () => _navigate(AppSection.tasks),
                    ),
                    StatCard(
                      label: 'Average marks',
                      value: '${data.stats.averageMarks}',
                      icon: Icons.grade_outlined,
                      onTap: () => _navigate(AppSection.tasks),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                SectionHeader('Class schedule'),
                Card(
                  child: data.currentBatch == null && data.nextBatch == null
                      ? const EmptyView(
                          'No classes scheduled',
                          message: 'Your batch schedule will appear here.',
                          icon: Icons.event_available_outlined,
                          compact: true,
                        )
                      : Column(
                          children: [
                            if (data.currentBatch != null)
                              ClassSlotCard(
                                label: "Today's class",
                                slot: data.currentBatch!,
                                onTap: () => _navigate(AppSection.courses),
                              ),
                            if (data.currentBatch != null &&
                                data.nextBatch != null)
                              const Divider(height: 1),
                            if (data.nextBatch != null)
                              ClassSlotCard(
                                label: 'Next class',
                                slot: data.nextBatch!,
                                onTap: () => _navigate(AppSection.courses),
                              ),
                          ],
                        ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SectionHeader(
                  'Your courses',
                  onTap: data.courseProgress.length > 2
                      ? () => _navigate(AppSection.courses)
                      : null,
                ),
                Card(
                  child: courses.isEmpty
                      ? const EmptyView(
                          'No enrolled courses',
                          message: 'Ask an admin to assign you to a batch.',
                          icon: Icons.menu_book_outlined,
                          compact: true,
                        )
                      : Column(
                          children: [
                            for (var i = 0; i < courses.length; i++) ...[
                              if (i > 0) const Divider(height: 1),
                              ListTile(
                                onTap: () => _navigate(AppSection.courses),
                                title: Text(
                                  courses[i].title,
                                  style: AppTextStyles.body.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: ProgressLine(courses[i].percent),
                                ),
                                trailing: Text('${courses[i].percent}%'),
                              ),
                            ],
                          ],
                        ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SectionHeader(
                  'Coming up',
                  onTap: () => _navigate(AppSection.tasks),
                  actionLabel: 'View all',
                ),
                Card(
                  child: assignments.isEmpty
                      ? const EmptyView(
                          'Nothing due soon',
                          icon: Icons.assignment_outlined,
                          compact: true,
                        )
                      : Column(
                          children: [
                            for (var i = 0; i < assignments.length; i++) ...[
                              if (i > 0) const Divider(height: 1),
                              ListTile(
                                onTap: () => _navigate(AppSection.tasks),
                                leading: const Icon(
                                  Icons.assignment_outlined,
                                  color: AppColors.ink2,
                                ),
                                title: Text(
                                  assignments[i].title,
                                  style: AppTextStyles.body.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  'Due ${Fmt.date(assignments[i].dueDate)}',
                                ),
                                trailing: StatusChip.status(
                                  assignments[i].mySubmission?.status,
                                ),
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
                Card(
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
                                title: Text(
                                  marks[i].assignmentTitle ?? 'Assignment',
                                  style: AppTextStyles.body.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  'Graded ${Fmt.date(marks[i].gradedAt)}',
                                ),
                                trailing: Text(
                                  '${marks[i].marks ?? 0}/${marks[i].maxMarks ?? 100}',
                                  style: AppTextStyles.body.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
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
                Card(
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
                                dense: true,
                                title: Text(
                                  notices[i].title,
                                  style: AppTextStyles.body.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(notices[i].content, maxLines: 2),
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
                        TextButton(
                          onPressed: _markAllRead,
                          child: const Text('Mark all read'),
                        ),
                      if (widget.onOpenNotifications != null)
                        TextButton(
                          onPressed: widget.onOpenNotifications,
                          child: const Text('Open'),
                        ),
                    ],
                  ),
                ),
                Card(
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
          icon: Icons.notifications_none,
          compact: true,
        );
      }
      return Column(
        children: [
          for (var i = 0; i < notices.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            ListTile(
              dense: true,
              leading: Icon(
                notices[i].isRead
                    ? Icons.notifications_none
                    : Icons.notifications_active_outlined,
                color: notices[i].isRead ? AppColors.muted : AppColors.accent,
              ),
              title: Text(
                notices[i].title,
                style: AppTextStyles.body.copyWith(
                  fontWeight: notices[i].isRead
                      ? FontWeight.w500
                      : FontWeight.w700,
                ),
              ),
              subtitle: Text(notices[i].content, maxLines: 1),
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
