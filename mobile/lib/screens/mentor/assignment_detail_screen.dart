import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/feedback.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/mentor_repository.dart';

/// Full-page assignment review with grading. Kept as a pushed route so back
/// behaves like an app instead of closing a floating dialog.
class AssignmentDetailScreen extends StatefulWidget {
  const AssignmentDetailScreen({
    super.key,
    required this.repo,
    required this.assignment,
  });

  final MentorRepository repo;
  final Assignment assignment;

  @override
  State<AssignmentDetailScreen> createState() => _AssignmentDetailScreenState();
}

class _AssignmentDetailScreenState extends State<AssignmentDetailScreen> {
  Future<Assignment>? _future;

  @override
  void initState() {
    super.initState();
    _future = widget.repo.assignment(widget.assignment.id);
  }

  void _reload() =>
      setState(() {
        _future = widget.repo.assignment(widget.assignment.id);
      });

  Future<void> _grade(Submission submission, int maxMarks) async {
    final marks = TextEditingController(
      text: submission.marks?.toString() ?? '',
    );
    final feedback = TextEditingController(text: submission.feedback ?? '');
    var busy = false;
    bool? saved;
    try {
      saved = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: Text('Grade ${submission.studentName ?? 'student'}'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: marks,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Marks (out of $maxMarks)',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: feedback,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Feedback'),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: busy
                    ? null
                    : () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: busy
                    ? null
                    : () async {
                        final value = int.tryParse(marks.text.trim());
                        if (value == null || value < 0 || value > maxMarks) {
                          AppFeedback.info(
                            context,
                            'Enter marks between 0 and $maxMarks.',
                          );
                          return;
                        }
                        setDialogState(() => busy = true);
                        try {
                          await widget.repo.grade(
                            widget.assignment.id,
                            submission.id,
                            value,
                            feedback.text.trim(),
                          );
                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext, true);
                          }
                        } on ApiException catch (error) {
                          if (dialogContext.mounted) {
                            AppFeedback.error(dialogContext, error);
                          }
                        } finally {
                          if (dialogContext.mounted) {
                            setDialogState(() => busy = false);
                          }
                        }
                      },
                child: busy
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save grade'),
              ),
            ],
          ),
        ),
      );
    } finally {
      marks.dispose();
      feedback.dispose();
    }
    if (saved != true || !mounted) return;
    _reload();
    AppFeedback.success(context, 'Grade saved.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Assignment'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _reload,
            icon: const Icon(Icons.refresh_outlined),
          ),
        ],
      ),
      body: FutureBuilder<Assignment>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingView(message: 'Opening assignment…');
          }
          if (snapshot.hasError) {
            return ErrorView(snapshot.error, onRetry: _reload);
          }
          final assignment = snapshot.data!;
          final submissions = assignment.submissions ?? const <Submission>[];
          return ScreenPadding(
            child: ListView(
              children: [
                PageHero(
                  eyebrow: assignment.batchName ?? 'Batch',
                  title: assignment.title,
                  subtitle:
                      'Due ${Fmt.date(assignment.dueDate)} · '
                      '${assignment.maxMarks} marks',
                  action: StatusChip.status(assignment.status),
                ),
                if (assignment.description != null &&
                    assignment.description!.isNotEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Text(
                        assignment.description!,
                        style: AppTextStyles.body,
                      ),
                    ),
                  ),
                if (assignment.instructions != null &&
                    assignment.instructions!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SectionHeader('Instructions'),
                          Text(
                            assignment.instructions!,
                            style: AppTextStyles.body,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                SectionHeader(
                  'Submissions',
                  subtitle: '${submissions.length} student submissions',
                ),
                Card(
                  child: submissions.isEmpty
                      ? const EmptyView(
                          'No submissions yet',
                          message:
                              'Students will appear here after they submit.',
                          icon: Icons.inbox_outlined,
                          compact: true,
                        )
                      : Column(
                          children: [
                            for (var i = 0; i < submissions.length; i++) ...[
                              if (i > 0) const Divider(height: 1),
                              ListTile(
                                leading: Avatar(
                                  submissions[i].studentName ?? 'Student',
                                  radius: 18,
                                ),
                                title: Text(
                                  submissions[i].studentName ?? 'Student',
                                  style: AppTextStyles.body.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  '${Fmt.date(submissions[i].submittedAt)} · '
                                  '${submissions[i].status.toLowerCase()}',
                                ),
                                trailing: FilledButton.tonal(
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(0, 34),
                                  ),
                                  onPressed: () => _grade(
                                    submissions[i],
                                    assignment.maxMarks,
                                  ),
                                  child: Text(
                                    submissions[i].marks == null
                                        ? 'Grade'
                                        : '${submissions[i].marks} marks',
                                  ),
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
    );
  }
}
