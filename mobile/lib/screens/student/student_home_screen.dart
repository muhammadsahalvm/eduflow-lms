import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/student_repository.dart';

class StudentHomeScreen extends StatefulWidget {
  const StudentHomeScreen({super.key, required this.user, required this.repo});

  final AuthUser user;
  final StudentRepository repo;

  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen> {
  Future<StudentDashboard>? _dashboard;
  Future<List<Notice>>? _notifications;

  @override
  void initState() {
    super.initState();
    _reload();
  }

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

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<StudentDashboard>(
      future: _dashboard,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView();
        }
        if (snapshot.hasError) {
          return ErrorView('${snapshot.error}', onRetry: _reload);
        }
        final data = snapshot.data!;
        return RefreshIndicator(
          color: AppColors.accent,
          backgroundColor: AppColors.paper2,
          onRefresh: _refresh,
          child: ScreenPadding(
            child: ListView(
              children: [
                Entrance(
                  child: Text(
                    'Hello, ${widget.user.firstName}',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Entrance(
                  delay: 60,
                  child: Text(
                    data.batchName != null
                        ? '${data.batchName}, ${data.courseTitle ?? ''}'
                        : 'Welcome to your learning space.',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.muted,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Entrance(
                  delay: 120,
                  child: GridView.count(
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
                        onTap: () {},
                      ),
                      StatCard(
                        label: 'Attendance',
                        value: '${data.stats.attendancePercent}%',
                        icon: Icons.fact_check_outlined,
                        color: AppColors.success,
                        tint: AppColors.successTint,
                      ),
                      StatCard(
                        label: 'Assignments due',
                        value: '${data.assignments.length}',
                        icon: Icons.assignment_outlined,
                        color: AppColors.warning,
                        tint: AppColors.warningTint,
                      ),
                      StatCard(
                        label: 'Average marks',
                        value: '${data.stats.averageMarks}',
                        icon: Icons.grade_outlined,
                        color: AppColors.secondary,
                        tint: AppColors.secondaryTint,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const SectionHeader('Your courses'),
                Card(
                  child: data.courseProgress.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(20),
                          child: Text(
                            'No enrolled courses yet.',
                            style: TextStyle(color: AppColors.muted),
                          ),
                        )
                      : Column(
                          children: [
                            for (var i = 0; i < data.courseProgress.length; i++)
                              Column(
                                children: [
                                  if (i > 0) const Divider(height: 1),
                                  Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                data.courseProgress[i].title,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              '${data.courseProgress[i].percent}%',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.primaryDark,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        ProgressLine(
                                          data.courseProgress[i].percent,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                ),
                const SizedBox(height: 20),
                SectionHeader(
                  'Coming up',
                  action: TextButton(
                    onPressed: _reload,
                    child: const Text('Refresh'),
                  ),
                ),
                Card(
                  child: data.assignments.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(20),
                          child: Text(
                            'No upcoming assignments.',
                            style: TextStyle(color: AppColors.muted),
                          ),
                        )
                      : Column(
                          children: data.assignments
                              .map(
                                (assignment) => ListTile(
                                  leading: const Icon(
                                    Icons.assignment_outlined,
                                    color: AppColors.primary,
                                  ),
                                  title: Text(
                                    assignment.title,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'Due ${Fmt.date(assignment.dueDate)}',
                                  ),
                                  trailing: StatusChip.status(
                                    assignment.mySubmission?.status,
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                ),
                const SizedBox(height: 20),
                const SectionHeader('Latest marks'),
                Card(
                  child: data.marks.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(20),
                          child: Text(
                            'No graded work yet.',
                            style: TextStyle(color: AppColors.muted),
                          ),
                        )
                      : Column(
                          children: data.marks
                              .map(
                                (submission) => ListTile(
                                  title: Text(
                                    submission.assignmentTitle ?? 'Assignment',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'Graded ${Fmt.date(submission.gradedAt)}',
                                  ),
                                  trailing: Text(
                                    '${submission.marks ?? 0}/${submission.maxMarks ?? 100}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.primaryDark,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                ),
                const SizedBox(height: 20),
                const SectionHeader('Notices'),
                Card(
                  child: data.notices.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(20),
                          child: Text(
                            'Nothing new.',
                            style: TextStyle(color: AppColors.muted),
                          ),
                        )
                      : Column(
                          children: data.notices
                              .map(
                                (notice) => ListTile(
                                  title: Text(
                                    notice.title,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${notice.content}\n${Fmt.relative(notice.createdAt)}',
                                    maxLines: 3,
                                  ),
                                  isThreeLine: true,
                                ),
                              )
                              .toList(),
                        ),
                ),
                const SizedBox(height: 20),
                SectionHeader(
                  'Notifications',
                  action: TextButton(
                    onPressed: () async {
                      await widget.repo.markAllNotificationsRead();
                      _reload();
                    },
                    child: const Text('Mark all read'),
                  ),
                ),
                Card(
                  child: _Notifications(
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

class _Notifications extends StatelessWidget {
  const _Notifications({
    required this.future,
    required this.repo,
    required this.onChanged,
  });

  final Future<List<Notice>>? future;
  final StudentRepository repo;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Notice>>(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Padding(
          padding: EdgeInsets.all(16),
          child: LinearProgressIndicator(),
        );
      }
      if (snapshot.hasError || snapshot.data!.isEmpty) {
        return const Padding(
          padding: EdgeInsets.all(20),
          child: Text(
            'You are all caught up.',
            style: TextStyle(color: AppColors.muted),
          ),
        );
      }
      return Column(
        children: snapshot.data!
            .map(
              (notice) => ListTile(
                leading: Icon(
                  notice.isRead
                      ? Icons.notifications_none
                      : Icons.notifications_active,
                  color: notice.isRead ? AppColors.muted : AppColors.primary,
                ),
                title: Text(
                  notice.title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  '${notice.content}\n${Fmt.relative(notice.createdAt)}',
                  maxLines: 3,
                ),
                isThreeLine: true,
                onTap: notice.isRead
                    ? null
                    : () async {
                        await repo.markNotificationRead(notice.id);
                        onChanged();
                      },
              ),
            )
            .toList(),
      );
    },
  );
}
