import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/feedback.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/student_repository.dart';

/// Full-screen submission view. Students can submit here, but never mark
/// lessons or grades themselves.
class StudentAssignmentScreen extends StatefulWidget {
  const StudentAssignmentScreen({
    super.key,
    required this.repo,
    required this.assignment,
  });

  final StudentRepository repo;
  final Assignment assignment;

  @override
  State<StudentAssignmentScreen> createState() =>
      _StudentAssignmentScreenState();
}

class _StudentAssignmentScreenState extends State<StudentAssignmentScreen> {
  late final TextEditingController _note;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _note = TextEditingController(
      text: widget.assignment.mySubmission?.feedback ?? '',
    );
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await widget.repo.submitAssignment(
        widget.assignment.id,
        _note.text.trim(),
      );
      if (!mounted) return;
      AppFeedback.success(context, 'Assignment submitted.');
      Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (mounted) AppFeedback.error(context, error);
    } on Object catch (error) {
      if (mounted) AppFeedback.error(context, error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final assignment = widget.assignment;
    final submission = assignment.mySubmission;
    final graded = submission?.marks != null;

    return Scaffold(
      appBar: AppBar(title: const Text('Assignment')),
      body: ScreenPadding(
        child: ListView(
          children: [
            PageHero(
              eyebrow: assignment.batchName ?? 'Assignment',
              title: assignment.title,
              subtitle:
                  'Due ${Fmt.date(assignment.dueDate)} · '
                  '${assignment.maxMarks} marks',
              action: StatusChip.status(submission?.status ?? 'PENDING'),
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
                      Text(assignment.instructions!, style: AppTextStyles.body),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            SectionHeader('Your submission'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _note,
                      readOnly: graded,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        labelText: 'Note or link',
                        hintText: 'Add a short note or a link to your work',
                      ),
                    ),
                    if (graded) ...[
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Grade: ${submission!.marks}/${assignment.maxMarks}',
                        style: AppTextStyles.body.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (submission.feedback != null &&
                          submission.feedback!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.xs),
                          child: Text(
                            submission.feedback!,
                            style: AppTextStyles.caption,
                          ),
                        ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    PrimaryButton(
                      label: graded
                          ? 'Submissions closed'
                          : submission != null
                          ? 'Update submission'
                          : 'Submit assignment',
                      busy: _saving,
                      onPressed: graded ? null : _submit,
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
