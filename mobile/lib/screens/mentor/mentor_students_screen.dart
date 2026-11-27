import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/mentor_repository.dart';

class MentorStudentsScreen extends StatefulWidget {
  const MentorStudentsScreen({super.key, required this.repo});

  final MentorRepository repo;

  @override
  State<MentorStudentsScreen> createState() => _MentorStudentsScreenState();
}

class _MentorStudentsScreenState extends State<MentorStudentsScreen> {
  final _search = TextEditingController();
  Future<MentorReport>? _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() => setState(() => _future = widget.repo.report());

  @override
  Widget build(BuildContext context) {
    return ScreenPadding(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Search students',
              prefixIcon: Icon(Icons.search),
              isDense: true,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: FutureBuilder<MentorReport>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingView();
                }
                if (snapshot.hasError) {
                  return ErrorView('${snapshot.error}', onRetry: _reload);
                }
                final query = _search.text.trim().toLowerCase();
                final students = snapshot.data!.students
                    .where(
                      (student) =>
                          query.isEmpty ||
                          student.name.toLowerCase().contains(query) ||
                          student.email.toLowerCase().contains(query) ||
                          student.admissionNumber.toLowerCase().contains(query),
                    )
                    .toList();
                if (students.isEmpty) {
                  return EmptyView(
                    'No students found',
                    message: 'Students assigned to your batches appear here.',
                    icon: Icons.school_outlined,
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async => _reload(),
                  child: ListView.separated(
                    itemCount: students.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final student = students[index];
                      return Card(
                        child: ListTile(
                          onTap: () => _openDetail(student),
                          leading: Avatar(student.name),
                          title: Text(
                            student.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            '${student.batchName ?? 'No batch'}, ${student.admissionNumber}',
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${student.stats.attendancePercent}%',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                              const Text(
                                'attendance',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openDetail(MentorStudent student) async {
    await showDialog(
      context: context,
      builder: (_) => _MentorStudentDialog(repo: widget.repo, student: student),
    );
  }
}

class _MentorStudentDialog extends StatefulWidget {
  const _MentorStudentDialog({required this.repo, required this.student});

  final MentorRepository repo;
  final MentorStudent student;

  @override
  State<_MentorStudentDialog> createState() => _MentorStudentDialogState();
}

class _MentorStudentDialogState extends State<_MentorStudentDialog> {
  Future<StudentDetail>? _detail;
  Future<AttendanceHistory>? _attendance;
  String? _error;

  @override
  void initState() {
    super.initState();
    _detail = widget.repo.student(widget.student.id);
    _attendance = widget.repo.studentAttendance(widget.student.id);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 720),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 12, 8),
              child: Row(
                children: [
                  Avatar(widget.student.name),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.student.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          widget.student.email,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      children: [
                        Chip(label: Text(widget.student.admissionNumber)),
                        Chip(
                          label: Text(widget.student.batchName ?? 'No batch'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _Metric(
                            '${widget.student.stats.courseProgress}%',
                            'course progress',
                          ),
                        ),
                        Expanded(
                          child: _Metric(
                            '${widget.student.stats.attendancePercent}%',
                            'attendance',
                          ),
                        ),
                        Expanded(
                          child: _Metric(
                            '${widget.student.stats.averageMarks}',
                            'avg marks',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Full profile',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 8),
                    FutureBuilder<StudentDetail>(
                      future: _detail,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Padding(
                            padding: EdgeInsets.all(12),
                            child: LinearProgressIndicator(),
                          );
                        }
                        if (snapshot.hasError) {
                          return Text(
                            '${snapshot.error}',
                            style: const TextStyle(
                              color: AppColors.danger,
                              fontSize: 12,
                            ),
                          );
                        }
                        final detail = snapshot.data!;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            InfoRow('Course', detail.courseTitle),
                            InfoRow('Phone', detail.phone),
                            InfoRow('Parent', detail.parentName),
                            InfoRow('Parent phone', detail.parentPhone),
                            InfoRow('Emergency', detail.emergencyContact),
                            InfoRow(
                              'Assignments',
                              '${detail.stats.assignmentsSubmitted} submitted',
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Recent submissions',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            if (detail.submissions.isEmpty)
                              const Text(
                                'No submissions yet.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.muted,
                                ),
                              ),
                            ...detail.submissions
                                .take(5)
                                .map(
                                  (submission) => ListTile(
                                    dense: true,
                                    title: Text(
                                      submission.assignmentTitle ??
                                          'Assignment',
                                    ),
                                    subtitle: Text(
                                      Fmt.date(submission.submittedAt),
                                    ),
                                    trailing: Text(
                                      submission.marks == null
                                          ? 'Not graded'
                                          : '${submission.marks}/${submission.maxMarks ?? 100}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Attendance history',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 8),
                    FutureBuilder<AttendanceHistory>(
                      future: _attendance,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Padding(
                            padding: EdgeInsets.all(12),
                            child: LinearProgressIndicator(),
                          );
                        }
                        if (snapshot.hasError) {
                          return Text(
                            '${snapshot.error}',
                            style: const TextStyle(
                              color: AppColors.danger,
                              fontSize: 12,
                            ),
                          );
                        }
                        final history = snapshot.data!;
                        return Column(
                          children: [
                            Row(
                              children: [
                                Text(
                                  '${history.percent}% overall',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${history.total} records',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ProgressLine(history.percent),
                            ...history.records
                                .take(8)
                                .map(
                                  (record) => ListTile(
                                    dense: true,
                                    title: Text(Fmt.date(record.date)),
                                    trailing: StatusChip.status(record.status),
                                  ),
                                ),
                          ],
                        );
                      },
                    ),
                    if (_error != null)
                      Text(
                        _error!,
                        style: const TextStyle(color: AppColors.danger),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.value, this.label);

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.primaryDark,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: AppColors.muted),
        ),
      ],
    ),
  );
}
