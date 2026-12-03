import 'package:flutter/material.dart';

import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/mentor_repository.dart';
import 'mentor_student_detail_screen.dart';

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

  void _reload() => setState(() {
    _future = widget.repo.report();
  });

  @override
  Widget build(BuildContext context) {
    return ScreenPadding(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHero(
            eyebrow: 'Your learners',
            title: 'Students',
            subtitle: 'Search your batches and open only what you need.',
          ),
          TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Search name, email or admission number',
              prefixIcon: Icon(Icons.search_rounded),
              isDense: true,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: FutureBuilder<MentorReport>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingView(message: 'Loading students…');
                }
                if (snapshot.hasError) {
                  return ErrorView(snapshot.error, onRetry: _reload);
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
                    query.isEmpty ? 'No students found' : 'No matches',
                    message: query.isEmpty
                        ? 'Students assigned to your batches appear here.'
                        : 'Try a different name, email or admission number.',
                    icon: Icons.school_outlined,
                  );
                }
                return RefreshIndicator(
                  color: AppColors.accent,
                  backgroundColor: AppColors.surface,
                  onRefresh: () async => _reload(),
                  child: ListView.separated(
                    padding: const EdgeInsets.only(bottom: 8),
                    itemCount: students.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final student = students[index];
                      final attendance = student.stats.attendancePercent;
                      return SoftCard(
                        padding: const EdgeInsets.all(14),
                        onTap: () => _openSummary(student),
                        child: Row(
                          children: [
                            Avatar(student.name, radius: 23),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    student.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.bodyStrong.copyWith(
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${student.batchName ?? 'No batch'} · '
                                    '${student.admissionNumber}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.caption.copyWith(
                                      fontSize: 11.5,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: ProgressLine(
                                          attendance,
                                          height: 5,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '$attendance%',
                                        style: AppTextStyles.caption.copyWith(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.accent,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: AppColors.muted,
                            ),
                          ],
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

  Future<void> _openSummary(MentorStudent student) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
        side: BorderSide(color: AppColors.line),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 3,
                  decoration: BoxDecoration(
                    color: AppColors.line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Avatar(student.name),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          student.name,
                          style: AppTextStyles.section.copyWith(fontSize: 17),
                        ),
                        Text(student.email, style: AppTextStyles.caption),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  _MiniMetric(
                    '${student.stats.attendancePercent}%',
                    'attendance',
                  ),
                  _MiniMetric('${student.stats.courseProgress}%', 'progress'),
                  _MiniMetric('${student.stats.averageMarks}', 'avg marks'),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton.icon(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  _openDetail(student, 3);
                },
                icon: const Icon(Icons.checklist_outlined),
                label: const Text('Manage lessons'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  _openDetail(student, 1);
                },
                icon: const Icon(Icons.person_outline),
                label: const Text('View full profile'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openDetail(MentorStudent student, int tab) async {
    await Navigator.of(context).push(
      AppPageRoute(
        child: MentorStudentDetailScreen(
          repo: widget.repo,
          student: student,
          initialTab: tab,
        ),
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric(this.value, this.label);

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
