import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/mentor_repository.dart';

class MentorTasksScreen extends StatefulWidget {
  const MentorTasksScreen({super.key, required this.repo});

  final MentorRepository repo;

  @override
  State<MentorTasksScreen> createState() => _MentorTasksScreenState();
}

class _MentorTasksScreenState extends State<MentorTasksScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  Future<List<Assignment>>? _assignments;
  Future<List<Notice>>? _announcements;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _reload();
  }

  void _reload() {
    setState(() {
      _assignments = widget.repo.assignments();
      _announcements = widget.repo.announcements();
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TabBar(
          controller: _tabs,
          labelColor: AppColors.primaryDark,
          unselectedLabelColor: AppColors.muted,
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(text: 'Assignments'),
            Tab(text: 'Announcements'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              FutureBuilder<List<Assignment>>(
                future: _assignments,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const LoadingView();
                  }
                  if (snapshot.hasError) {
                    return ErrorView('${snapshot.error}', onRetry: _reload);
                  }
                  if (snapshot.data!.isEmpty) {
                    return const EmptyView(
                      'No assignments yet',
                      icon: Icons.assignment_outlined,
                    );
                  }
                  return RefreshIndicator(
                    onRefresh: () async => _reload(),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                      itemCount: snapshot.data!.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final assignment = snapshot.data![index];
                        return Card(
                          child: ListTile(
                            onTap: () => _openAssignment(assignment),
                            leading: const Icon(
                              Icons.assignment_outlined,
                              color: AppColors.primary,
                            ),
                            title: Text(
                              assignment.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: Text(
                              '${assignment.batchName ?? ''}, due ${Fmt.date(assignment.dueDate)}',
                            ),
                            trailing: Chip(
                              label: Text(
                                '${assignment.submissionCount ?? 0}/${assignment.gradedCount ?? 0}',
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
              FutureBuilder<List<Notice>>(
                future: _announcements,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const LoadingView();
                  }
                  if (snapshot.hasError) {
                    return ErrorView('${snapshot.error}', onRetry: _reload);
                  }
                  return Stack(
                    children: [
                      if (snapshot.data!.isEmpty)
                        const EmptyView(
                          'No announcements yet',
                          message: 'Publish one for your batches.',
                          icon: Icons.campaign_outlined,
                        )
                      else
                        ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                          itemCount: snapshot.data!.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final notice = snapshot.data![index];
                            return Card(
                              child: ListTile(
                                title: Text(
                                  notice.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                                subtitle: Text(
                                  '${notice.content}\n${Fmt.relative(notice.createdAt)}',
                                  maxLines: 3,
                                ),
                                isThreeLine: true,
                              ),
                            );
                          },
                        ),
                      Positioned(
                        right: 16,
                        bottom: 16,
                        child: FloatingActionButton(
                          onPressed: _newAnnouncement,
                          child: const Icon(Icons.add),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _openAssignment(Assignment assignment) async {
    await showDialog(
      context: context,
      builder: (_) => _AssignmentDialog(
        repo: widget.repo,
        assignment: assignment,
        onGraded: _reload,
      ),
    );
  }

  Future<void> _newAnnouncement() async {
    final title = TextEditingController();
    final content = TextEditingController();
    final form = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('New announcement'),
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: title,
                decoration: const InputDecoration(labelText: 'Title'),
                validator: (value) =>
                    (value == null || value.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: content,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Message'),
                validator: (value) =>
                    (value == null || value.trim().isEmpty) ? 'Required' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            child: const Text('Publish'),
            onPressed: () async {
              if (!form.currentState!.validate()) return;
              try {
                await widget.repo.createAnnouncement(
                  title.text.trim(),
                  content.text.trim(),
                  'ALL',
                );
                if (dialogContext.mounted) Navigator.pop(dialogContext, true);
              } on ApiException catch (error) {
                if (dialogContext.mounted) {
                  ScaffoldMessenger.of(dialogContext)
                      .showSnackBar(SnackBar(content: Text(error.message)));
                }
              }
            },
          ),
        ],
      ),
    );
    if (saved == true) {
      _reload();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Announcement published.')),
        );
      }
    }
  }
}

class _AssignmentDialog extends StatefulWidget {
  const _AssignmentDialog({
    required this.repo,
    required this.assignment,
    required this.onGraded,
  });

  final MentorRepository repo;
  final Assignment assignment;
  final VoidCallback onGraded;

  @override
  State<_AssignmentDialog> createState() => _AssignmentDialogState();
}

class _AssignmentDialogState extends State<_AssignmentDialog> {
  Future<Assignment>? _future;
  String? _error;

  @override
  void initState() {
    super.initState();
    _future = widget.repo.assignment(widget.assignment.id);
  }

  void _reload() =>
      setState(() => _future = widget.repo.assignment(widget.assignment.id));

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 720),
        child: FutureBuilder<Assignment>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const LoadingView();
            }
            if (snapshot.hasError) {
              return ErrorView('${snapshot.error}', onRetry: _reload);
            }
            final assignment = snapshot.data!;
            final submissions = assignment.submissions ?? const <Submission>[];
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 12, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          assignment.title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    '${assignment.batchName ?? ''}, due ${Fmt.date(assignment.dueDate)}, max ${assignment.maxMarks} marks',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                ),
                if (assignment.description != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: Text(
                      assignment.description!,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                const SizedBox(height: 12),
                Expanded(
                  child: submissions.isEmpty
                      ? const EmptyView(
                          'No submissions yet',
                          icon: Icons.inbox_outlined,
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: submissions.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final submission = submissions[index];
                            return Card(
                              child: ListTile(
                                leading: Avatar(
                                  submission.studentName ?? 'Student',
                                  radius: 18,
                                ),
                                title: Text(
                                  submission.studentName ??
                                      submission.studentEmail ??
                                      'Student',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  '${Fmt.date(submission.submittedAt)}, ${submission.status.toLowerCase()}',
                                ),
                                trailing: FilledButton.tonal(
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(0, 34),
                                  ),
                                  onPressed: () =>
                                      _grade(submission, assignment.maxMarks),
                                  child: Text(
                                    submission.marks == null
                                        ? 'Grade'
                                        : '${submission.marks} marks',
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: AppColors.danger),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _grade(Submission submission, int maxMarks) async {
    final marks = TextEditingController(
      text: submission.marks?.toString() ?? '',
    );
    final feedback = TextEditingController(text: submission.feedback ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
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
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            child: const Text('Save grade'),
            onPressed: () async {
              final value = int.tryParse(marks.text.trim());
              if (value == null || value < 0 || value > maxMarks) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(content: Text('Enter valid marks.')),
                );
                return;
              }
              try {
                await widget.repo.grade(
                  widget.assignment.id,
                  submission.id,
                  value,
                  feedback.text.trim(),
                );
                if (dialogContext.mounted) Navigator.pop(dialogContext, true);
              } on ApiException catch (error) {
                if (dialogContext.mounted) {
                  ScaffoldMessenger.of(dialogContext)
                      .showSnackBar(SnackBar(content: Text(error.message)));
                }
              }
            },
          ),
        ],
      ),
    );
    if (saved == true) {
      _reload();
      widget.onGraded();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Grade saved.')));
      }
    }
  }
}
