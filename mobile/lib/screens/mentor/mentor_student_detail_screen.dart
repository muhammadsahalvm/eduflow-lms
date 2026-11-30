import 'package:flutter/material.dart';

import '../../core/feedback.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/mentor_repository.dart';

/// Mentor-side learner detail. Heavy profile, attendance and lesson data is
/// fetched only when the mentor opens that tab.
class MentorStudentDetailScreen extends StatefulWidget {
  const MentorStudentDetailScreen({
    super.key,
    required this.repo,
    required this.student,
    this.initialTab = 0,
  });

  final MentorRepository repo;
  final MentorStudent student;
  final int initialTab;

  @override
  State<MentorStudentDetailScreen> createState() =>
      _MentorStudentDetailScreenState();
}

class _MentorStudentDetailScreenState extends State<MentorStudentDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  Future<StudentDetail>? _profile;
  Future<AttendanceHistory>? _attendance;
  Future<MentorStudentLessons>? _lessons;
  final Set<String> _busyLessonIds = <String>{};

  @override
  void initState() {
    super.initState();
    _tabs = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 3),
    );
    _loadFor(_tabs.index);
    _tabs.addListener(() {
      if (!_tabs.indexIsChanging) _loadFor(_tabs.index);
    });
  }

  void _loadFor(int index) {
    switch (index) {
      case 1:
        _profile ??= widget.repo.student(widget.student.id);
        break;
      case 2:
        _attendance ??= widget.repo.studentAttendance(widget.student.id);
        break;
      case 3:
        _loadLessons();
        break;
    }
  }

  void _loadLessons() {
    final batchId = widget.student.batchId;
    if (batchId == null) return;
    setState(() {
      _lessons = widget.repo.studentLessons(batchId, widget.student.id);
    });
  }

  void _reloadLessons() {
    if (mounted) setState(() => _lessons = null);
    _loadLessons();
  }

  Future<void> _toggleLesson(MentorLesson lesson) async {
    final batchId = widget.student.batchId;
    if (batchId == null || _busyLessonIds.contains(lesson.id)) return;
    setState(() => _busyLessonIds.add(lesson.id));
    try {
      await widget.repo.setStudentLesson(
        batchId,
        widget.student.id,
        lesson.id,
        completed: !lesson.completed,
      );
      if (mounted) {
        _reloadLessons();
        AppFeedback.success(context, 'Lesson completion updated.');
      }
    } on Object catch (error) {
      if (mounted) AppFeedback.error(context, error);
    } finally {
      if (mounted) setState(() => _busyLessonIds.remove(lesson.id));
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stats = widget.student.stats;
    return Scaffold(
      appBar: AppBar(title: Text(widget.student.name)),
      body: Column(
        children: [
          ScreenPadding(
            child: PageHero(
              eyebrow: widget.student.admissionNumber,
              title: widget.student.name,
              subtitle:
                  '${widget.student.batchName ?? 'No batch'} · '
                  '${widget.student.email}',
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _Metric('${stats.courseProgress}%', 'progress'),
                _Metric('${stats.attendancePercent}%', 'attendance'),
                _Metric('${stats.averageMarks}', 'avg marks'),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TabBar(
            controller: _tabs,
            labelColor: AppColors.accent,
            unselectedLabelColor: AppColors.muted,
            indicatorColor: AppColors.accent,
            isScrollable: true,
            tabs: const [
              Tab(text: 'Overview'),
              Tab(text: 'Profile'),
              Tab(text: 'Attendance'),
              Tab(text: 'Lessons'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                _Overview(student: widget.student),
                FutureBuilder<StudentDetail>(
                  future: _profile,
                  builder: (context, snapshot) {
                    if (_profile == null ||
                        snapshot.connectionState == ConnectionState.waiting) {
                      return const InlineLoader(message: 'Opening profile…');
                    }
                    if (snapshot.hasError) {
                      return ErrorView(
                        snapshot.error,
                        onRetry: () {
                          setState(() => _profile = null);
                          _loadFor(1);
                        },
                      );
                    }
                    final detail = snapshot.data!;
                    return ScreenPadding(
                      child: ListView(
                        children: [
                          InfoRow('Course', detail.courseTitle),
                          InfoRow('Phone', detail.phone),
                          InfoRow('Parent', detail.parentName),
                          InfoRow('Parent phone', detail.parentPhone),
                          InfoRow('Emergency', detail.emergencyContact),
                          InfoRow(
                            'Submissions',
                            '${detail.stats.assignmentsSubmitted} submitted',
                          ),
                          const SizedBox(height: AppSpacing.md),
                          SectionHeader(
                            'Recent submissions',
                            subtitle: '${detail.submissions.length} total',
                          ),
                          if (detail.submissions.isEmpty)
                            const EmptyView(
                              'No submissions yet',
                              icon: Icons.inbox_outlined,
                              compact: true,
                            )
                          else
                            Card(
                              child: Column(
                                children: [
                                  for (final submission
                                      in detail.submissions.take(5)) ...[
                                    ListTile(
                                      dense: true,
                                      title: Text(
                                        submission.assignmentTitle ??
                                            'Assignment',
                                        style: AppTextStyles.body.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      subtitle: Text(
                                        Fmt.date(submission.submittedAt),
                                      ),
                                      trailing: Text(
                                        submission.marks == null
                                            ? 'Not graded'
                                            : '${submission.marks}/${submission.maxMarks ?? 100}',
                                        style: AppTextStyles.caption,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
                FutureBuilder<AttendanceHistory>(
                  future: _attendance,
                  builder: (context, snapshot) {
                    if (_attendance == null ||
                        snapshot.connectionState == ConnectionState.waiting) {
                      return const InlineLoader(message: 'Opening attendance…');
                    }
                    if (snapshot.hasError) {
                      return ErrorView(
                        snapshot.error,
                        onRetry: () {
                          setState(() => _attendance = null);
                          _loadFor(2);
                        },
                      );
                    }
                    final history = snapshot.data!;
                    return ScreenPadding(
                      child: ListView(
                        children: [
                          PageHero(
                            title: '${history.percent}%',
                            subtitle: '${history.total} classes recorded',
                          ),
                          Card(
                            child: history.records.isEmpty
                                ? const EmptyView(
                                    'No attendance records',
                                    icon: Icons.calendar_month_outlined,
                                    compact: true,
                                  )
                                : Column(
                                    children: [
                                      for (final record in history.records.take(
                                        8,
                                      )) ...[
                                        ListTile(
                                          dense: true,
                                          title: Text(Fmt.date(record.date)),
                                          subtitle: record.remarks == null
                                              ? null
                                              : Text(record.remarks!),
                                          trailing: StatusChip.status(
                                            record.status,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                _LessonsTab(
                  future: _lessons,
                  batchId: widget.student.batchId,
                  busyIds: _busyLessonIds,
                  onToggle: _toggleLesson,
                  onRetry: _reloadLessons,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({required this.student});

  final MentorStudent student;

  @override
  Widget build(BuildContext context) {
    final stats = student.stats;
    return ScreenPadding(
      child: ListView(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader('At a glance'),
                  InfoRow('Admission number', student.admissionNumber),
                  InfoRow('Batch', student.batchName),
                  InfoRow('Attendance records', '${stats.attendanceRecords}'),
                  InfoRow(
                    'Assignments submitted',
                    '${stats.assignmentsSubmitted}',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const Text(
            'Open Profile or Lessons above only when you need the full detail.',
            style: AppTextStyles.caption,
          ),
        ],
      ),
    );
  }
}

class _LessonsTab extends StatelessWidget {
  const _LessonsTab({
    required this.future,
    required this.batchId,
    required this.busyIds,
    required this.onToggle,
    required this.onRetry,
  });

  final Future<MentorStudentLessons>? future;
  final String? batchId;
  final Set<String> busyIds;
  final void Function(MentorLesson lesson) onToggle;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (batchId == null) {
      return const EmptyView(
        'No batch assigned',
        message: 'Assign this student to a batch to manage lessons.',
        icon: Icons.groups_outlined,
      );
    }
    return FutureBuilder<MentorStudentLessons>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting ||
            future == null) {
          return const InlineLoader(message: 'Opening lessons…');
        }
        if (snapshot.hasError) {
          return ErrorView(snapshot.error, onRetry: onRetry);
        }
        final lessons = snapshot.data!.lessons;
        if (lessons.isEmpty) {
          return const EmptyView(
            'No lessons published',
            message: 'Lessons in this batch course will appear here.',
            icon: Icons.playlist_play_outlined,
          );
        }
        return ScreenPadding(
          child: ListView.separated(
            itemCount: lessons.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final lesson = lessons[index];
              final busy = busyIds.contains(lesson.id);
              return Card(
                child: CheckboxListTile(
                  value: lesson.completed,
                  onChanged: busy ? null : (_) => onToggle(lesson),
                  title: Text(
                    lesson.title,
                    style: AppTextStyles.body.copyWith(
                      fontWeight: FontWeight.w600,
                      decoration: lesson.completed
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  subtitle: Text(
                    lesson.markedByMentor
                        ? '${lesson.moduleTitle} · marked by you'
                        : lesson.moduleTitle,
                  ),
                  secondary: busy
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : null,
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.value, this.label);

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: AppTextStyles.section),
          Text(label, style: AppTextStyles.caption),
        ],
      ),
    ),
  );
}
