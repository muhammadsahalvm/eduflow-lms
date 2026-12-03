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
      body: BlushBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 14, 2),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Back',
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    Expanded(
                      child: Text(
                        'Assignment',
                        style: AppTextStyles.section.copyWith(fontSize: 16),
                      ),
                    ),
                    StatusChip.status(submission?.status ?? 'PENDING'),
                  ],
                ),
              ),
              Expanded(
                child: ScreenPadding(
                  child: ListView(
                    children: [
                      _AssignmentHero(
                        assignment: assignment,
                        submission: submission,
                      ),
                      if (assignment.description != null &&
                          assignment.description!.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.lg),
                        SectionHeader('Overview'),
                        SoftCard(
                          padding: const EdgeInsets.all(18),
                          child: Text(
                            assignment.description!,
                            style: AppTextStyles.body.copyWith(fontSize: 13.5),
                          ),
                        ),
                      ],
                      if (assignment.instructions != null &&
                          assignment.instructions!.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.lg),
                        SectionHeader('Instructions'),
                        SoftCard(
                          padding: const EdgeInsets.all(18),
                          child: Text(
                            assignment.instructions!,
                            style: AppTextStyles.body.copyWith(fontSize: 13.5),
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      SectionHeader(
                        'Your submission',
                        subtitle: graded
                            ? 'Graded submissions are read-only'
                            : 'Add a note or a link to your work',
                      ),
                      SoftCard(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextField(
                              controller: _note,
                              readOnly: graded,
                              maxLines: 5,
                              decoration: const InputDecoration(
                                labelText: 'Note or link',
                                hintText:
                                    'Add a short note or a link to your work',
                              ),
                            ),
                            if (graded) ...[
                              const SizedBox(height: AppSpacing.md),
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: AppColors.positiveSoft,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.md,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const IconBadge(
                                          icon: Icons.grade_outlined,
                                          color: AppColors.positive,
                                          tint: AppColors.surface,
                                          size: 34,
                                        ),
                                        const SizedBox(width: 10),
                                        Text(
                                          'Grade: ${submission!.marks}/'
                                          '${assignment.maxMarks}',
                                          style: AppTextStyles.bodyStrong
                                              .copyWith(
                                                fontSize: 14,
                                                color: AppColors.positive,
                                              ),
                                        ),
                                      ],
                                    ),
                                    if (submission.feedback != null &&
                                        submission.feedback!.isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Text(
                                        submission.feedback!,
                                        style: AppTextStyles.caption.copyWith(
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ],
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
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AssignmentHero extends StatelessWidget {
  const _AssignmentHero({required this.assignment, required this.submission});

  final Assignment assignment;
  final Submission? submission;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.accent, AppColors.accent2],
        ),
        borderRadius: BorderRadius.circular(AppRadius.hero),
        boxShadow: AppShadows.lifted,
      ),
      child: Stack(
        children: [
          Positioned(
            right: -26,
            bottom: -44,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                assignment.batchName ?? 'ASSIGNMENT',
                style: const TextStyle(
                  fontFamily: AppFonts.display,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                assignment.title,
                style: AppTextStyles.title.copyWith(
                  color: Colors.white,
                  fontSize: 21,
                  height: 1.22,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _HeroFact(
                    icon: Icons.event_outlined,
                    label: 'Due',
                    value: Fmt.date(assignment.dueDate),
                  ),
                  const SizedBox(width: 18),
                  _HeroFact(
                    icon: Icons.stars_outlined,
                    label: 'Marks',
                    value: '${assignment.maxMarks}',
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroFact extends StatelessWidget {
  const _HeroFact({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Icon(icon, size: 14, color: Colors.white),
        ),
        const SizedBox(width: 7),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontFamily: AppFonts.body,
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.75),
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontFamily: AppFonts.display,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
