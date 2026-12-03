import 'package:flutter/material.dart';

import '../../core/feedback.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';

/// A real pushed page for batch details. It shows a compact summary first and
/// only reveals the full roll call when the learner asks for it.
class BatchDetailScreen extends StatefulWidget {
  const BatchDetailScreen({
    super.key,
    required this.batch,
    required this.detail,
    this.canManage = false,
    this.onDelete,
    this.onAssignStudents,
    this.onRemoveStudent,
  });

  final BatchRow batch;
  final Future<BatchDetail> Function() detail;
  final bool canManage;
  final Future<void> Function()? onDelete;
  final Future<bool> Function(List<StudentRow> existing)? onAssignStudents;
  final Future<void> Function(StudentRow student)? onRemoveStudent;

  @override
  State<BatchDetailScreen> createState() => _BatchDetailScreenState();
}

class _BatchDetailScreenState extends State<BatchDetailScreen> {
  Future<BatchDetail>? _future;
  bool _showAllStudents = false;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    _future = widget.detail();
  }

  void _reload() => setState(() {
      _future = widget.detail();
    });

  Future<void> _assignStudents(List<StudentRow> existing) async {
    final callback = widget.onAssignStudents;
    if (callback == null) return;
    final saved = await callback(existing);
    if (saved && mounted) Navigator.pop(context, 'changed');
  }

  Future<void> _removeStudent(StudentRow student) async {
    final callback = widget.onRemoveStudent;
    if (callback == null) return;
    try {
      await callback(student);
      if (!mounted) return;
      AppFeedback.success(context, '${student.name} removed from batch.');
      Navigator.pop(context, 'changed');
    } on Object catch (error) {
      if (mounted) AppFeedback.error(context, error);
    }
  }

  Future<void> _confirmDelete() async {
    if (_deleting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete batch?'),
        content: Text(
          '${widget.batch.name} will be removed. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.negative),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _deleting = true);
    try {
      await widget.onDelete?.call();
      if (mounted) Navigator.pop(context, 'deleted');
    } on Object catch (error) {
      if (mounted) AppFeedback.error(context, error);
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Batch details'),
        actions: [
          if (widget.canManage && widget.onDelete != null)
            IconButton(
              tooltip: 'Delete batch',
              onPressed: _deleting ? null : _confirmDelete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: FutureBuilder<BatchDetail>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingView(message: 'Opening batch…');
          }
          if (snapshot.hasError) {
            return ErrorView(snapshot.error, onRetry: _reload);
          }
          final detail = snapshot.data!;
          final students = detail.students;
          final visible = _showAllStudents
              ? students
              : students.take(4).toList();
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ScreenPadding(
              child: ListView(
                children: [
                  PageHero(
                    eyebrow: detail.code,
                    title: detail.name,
                    subtitle: detail.courseTitle,
                    action: StatusChip.status(detail.status),
                  ),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SectionHeader('Schedule'),
                          InfoRow(
                            'Class days',
                            detail.classDays.isEmpty
                                ? null
                                : detail.scheduleDays,
                          ),
                          InfoRow('Class time', detail.classTime),
                          InfoRow(
                            'Starts',
                            detail.startDate == null
                                ? null
                                : Fmt.date(detail.startDate),
                          ),
                          InfoRow(
                            'Ends',
                            detail.endDate == null
                                ? null
                                : Fmt.date(detail.endDate),
                          ),
                          InfoRow('Mentor', detail.mentorName),
                          InfoRow('Students', '${detail.studentCount}'),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  SectionHeader(
                    'Students',
                    subtitle: '${students.length} in this batch',
                    action: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.canManage && widget.onAssignStudents != null)
                          TextButton.icon(
                            onPressed: () => _assignStudents(students),
                            icon: const Icon(
                              Icons.person_add_outlined,
                              size: 16,
                            ),
                            label: const Text('Assign'),
                          ),
                        if (students.length > 4)
                          TextButton(
                            onPressed: () => setState(
                              () => _showAllStudents = !_showAllStudents,
                            ),
                            child: Text(
                              _showAllStudents ? 'Show less' : 'View all',
                            ),
                          ),
                      ],
                    ),
                  ),
                  Card(
                    child: students.isEmpty
                        ? const EmptyView(
                            'No students assigned',
                            message:
                                'Assign students from the admin workspace.',
                            icon: Icons.people_outline,
                            compact: true,
                          )
                        : Column(
                            children: [
                              for (var i = 0; i < visible.length; i++) ...[
                                if (i > 0) const Divider(height: 1),
                                ListTile(
                                  leading: Avatar(
                                    visible[i].name.isEmpty
                                        ? visible[i].email
                                        : visible[i].name,
                                    radius: 18,
                                  ),
                                  title: Text(
                                    visible[i].name.isEmpty
                                        ? visible[i].email
                                        : visible[i].name,
                                    style: AppTextStyles.body.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    [
                                          visible[i].admissionNumber,
                                          visible[i].email,
                                        ]
                                        .where((part) => part.isNotEmpty)
                                        .join(' · '),
                                  ),
                                  trailing:
                                      widget.canManage &&
                                          widget.onRemoveStudent != null
                                      ? IconButton(
                                          tooltip: 'Remove student',
                                          onPressed: () =>
                                              _removeStudent(visible[i]),
                                          icon: const Icon(
                                            Icons.person_remove_outlined,
                                            size: 18,
                                          ),
                                        )
                                      : null,
                                ),
                              ],
                            ],
                          ),
                  ),
                  if (widget.canManage) ...[
                    const SizedBox(height: AppSpacing.lg),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.pop(context, 'edit'),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit batch'),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

extension _BatchDetailSchedule on BatchDetail {
  String get scheduleDays {
    const labels = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    final days = [...classDays]..sort();
    return days.map((day) => labels[day % 7]).join(', ');
  }
}
