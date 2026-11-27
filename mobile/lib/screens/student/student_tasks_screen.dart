import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/student_repository.dart';

class StudentTasksScreen extends StatefulWidget {
  const StudentTasksScreen({super.key, required this.repo});

  final StudentRepository repo;

  @override
  State<StudentTasksScreen> createState() => _StudentTasksScreenState();
}

class _StudentTasksScreenState extends State<StudentTasksScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  Future<List<Assignment>>? _assignments;
  Future<List<Notice>>? _notices;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _reload();
  }

  void _reload() {
    setState(() {
      _assignments = widget.repo.assignments();
      _notices = widget.repo.announcements();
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
            Tab(text: 'Notices'),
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
                        final submission = assignment.mySubmission;
                        return Card(
                          child: ListTile(
                            onTap: () => _showSubmitDialog(assignment),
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
                              'Due ${Fmt.date(assignment.dueDate)}, ${assignment.maxMarks} marks',
                            ),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                if (submission?.marks != null)
                                  Text(
                                    '${submission!.marks}/${assignment.maxMarks}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.primaryDark,
                                      fontSize: 14,
                                    ),
                                  )
                                else
                                  StatusChip.status(
                                    submission?.status ?? 'PENDING',
                                  ),
                                const SizedBox(height: 2),
                                const Text(
                                  'tap to submit',
                                  style: TextStyle(
                                    fontSize: 9,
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
              FutureBuilder<List<Notice>>(
                future: _notices,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const LoadingView();
                  }
                  if (snapshot.hasError) {
                    return ErrorView('${snapshot.error}', onRetry: _reload);
                  }
                  if (snapshot.data!.isEmpty) {
                    return const EmptyView(
                      'No notices yet',
                      icon: Icons.campaign_outlined,
                    );
                  }
                  return RefreshIndicator(
                    onRefresh: () async => _reload(),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                      itemCount: snapshot.data!.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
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
                              '${notice.content}\n${notice.author ?? 'EduFlow'}, ${Fmt.relative(notice.createdAt)}',
                              maxLines: 3,
                            ),
                            isThreeLine: true,
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _showSubmitDialog(Assignment assignment) async {
    final content = TextEditingController(
      text: assignment.mySubmission?.feedback ?? '',
    );
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(assignment.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (assignment.description != null) ...[
              Text(
                assignment.description!,
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
            ],
            Text(
              'Due ${Fmt.date(assignment.dueDate)}, ${assignment.maxMarks} marks',
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: content,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Your submission note',
                hintText: 'Add a short note or link',
              ),
            ),
            if (assignment.mySubmission != null) ...[
              const SizedBox(height: 10),
              StatusChip.status(assignment.mySubmission!.status),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
          FilledButton(
            child: const Text('Submit'),
            onPressed: () async {
              try {
                await widget.repo.submitAssignment(
                  assignment.id,
                  content.text.trim(),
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Assignment submitted.')));
      }
    }
  }
}
