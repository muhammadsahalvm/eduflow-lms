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
      body: BlushBackground(
        child: SafeArea(
          child: FutureBuilder<BatchDetail>(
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
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 2),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Back',
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                        Expanded(
                          child: Text(
                            'Batch details',
                            style: AppTextStyles.section.copyWith(fontSize: 16),
                          ),
                        ),
                        if (widget.canManage && widget.onDelete != null)
                          IconButton(
                            tooltip: 'Delete batch',
                            onPressed: _deleting ? null : _confirmDelete,
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: AppColors.negative,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.accent,
                      backgroundColor: AppColors.surface,
                      onRefresh: () async => _reload(),
                      child: ScreenPadding(
                        child: ListView(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    AppColors.accent,
                                    AppColors.accent2,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.hero,
                                ),
                                boxShadow: AppShadows.lifted,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    detail.code.isEmpty
                                        ? 'BATCH'
                                        : detail.code.toUpperCase(),
                                    style: const TextStyle(
                                      fontFamily: AppFonts.display,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.1,
                                      color: Colors.white70,
                                    ),
                                  ),
                                  const SizedBox(height: 7),
                                  Text(
                                    detail.name,
                                    style: AppTextStyles.title.copyWith(
                                      color: Colors.white,
                                      fontSize: 22,
                                      height: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    detail.courseTitle,
                                    style: AppTextStyles.caption.copyWith(
                                      color: Colors.white.withValues(
                                        alpha: 0.85,
                                      ),
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Row(
                                    children: [
                                      _HeroStat(
                                        '${detail.studentCount}',
                                        'Students',
                                      ),
                                      const SizedBox(width: 22),
                                      _HeroStat(
                                        detail.scheduleDays.isEmpty
                                            ? '—'
                                            : detail.scheduleDays,
                                        'Class days',
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            const SectionHeader('Schedule'),
                            SoftCard(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 10,
                              ),
                              child: Column(
                                children: [
                                  InfoRow(
                                    'Class days',
                                    detail.classDays.isEmpty
                                        ? null
                                        : detail.scheduleDays,
                                  ),
                                  const Divider(height: 1),
                                  InfoRow('Class time', detail.classTime),
                                  const Divider(height: 1),
                                  InfoRow(
                                    'Starts',
                                    detail.startDate == null
                                        ? null
                                        : Fmt.date(detail.startDate),
                                  ),
                                  const Divider(height: 1),
                                  InfoRow(
                                    'Ends',
                                    detail.endDate == null
                                        ? null
                                        : Fmt.date(detail.endDate),
                                  ),
                                  const Divider(height: 1),
                                  InfoRow('Mentor', detail.mentorName),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            SectionHeader(
                              'Students',
                              subtitle: '${students.length} in this batch',
                              action: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (widget.canManage &&
                                      widget.onAssignStudents != null)
                                    TextButton.icon(
                                      onPressed: () => _assignStudents(students),
                                      icon: const Icon(
                                        Icons.person_add_alt_1_rounded,
                                        size: 16,
                                      ),
                                      label: const Text('Assign'),
                                    ),
                                  if (students.length > 4)
                                    TextButton(
                                      onPressed: () => setState(
                                        () => _showAllStudents =
                                            !_showAllStudents,
                                      ),
                                      child: Text(
                                        _showAllStudents
                                            ? 'Show less'
                                            : 'View all',
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            SoftCard(
                              padding: const EdgeInsets.symmetric(vertical: 6),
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
                                        for (
                                          var i = 0;
                                          i < visible.length;
                                          i++
                                        ) ...[
                                          if (i > 0) const Divider(height: 1),
                                          ListTile(
                                            leading: Avatar(
                                              visible[i].name.isEmpty
                                                  ? visible[i].email
                                                  : visible[i].name,
                                              radius: 19,
                                            ),
                                            title: Text(
                                              visible[i].name.isEmpty
                                                  ? visible[i].email
                                                  : visible[i].name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTextStyles.bodyStrong
                                                  .copyWith(fontSize: 13.5),
                                            ),
                                            subtitle: Text(
                                              [
                                                    visible[i].admissionNumber,
                                                    visible[i].email,
                                                  ]
                                                  .where(
                                                    (part) => part.isNotEmpty,
                                                  )
                                                  .join(' · '),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTextStyles.caption
                                                  .copyWith(fontSize: 11.5),
                                            ),
                                            trailing:
                                                widget.canManage &&
                                                    widget.onRemoveStudent !=
                                                        null
                                                ? IconButton(
                                                    tooltip: 'Remove student',
                                                    onPressed: () =>
                                                        _removeStudent(
                                                          visible[i],
                                                        ),
                                                    icon: const Icon(
                                                      Icons
                                                          .person_remove_outlined,
                                                      size: 18,
                                                      color: AppColors.muted,
                                                    ),
                                                  )
                                                : null,
                                            dense: true,
                                          ),
                                        ],
                                      ],
                                    ),
                            ),
                            if (widget.canManage) ...[
                              const SizedBox(height: AppSpacing.lg),
                              OutlinedButton.icon(
                                onPressed: () =>
                                    Navigator.pop(context, 'edit'),
                                icon: const Icon(Icons.edit_outlined),
                                label: const Text('Edit batch'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat(this.value, this.label);

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: AppFonts.display,
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            letterSpacing: -0.4,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontFamily: AppFonts.body,
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: Colors.white.withValues(alpha: 0.78),
          ),
        ),
      ],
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
