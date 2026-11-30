import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/student_repository.dart';
import 'student_assignment_detail_screen.dart';

class StudentTasksScreen extends StatefulWidget {
  const StudentTasksScreen({super.key, required this.repo});

  final StudentRepository repo;

  @override
  State<StudentTasksScreen> createState() => _StudentTasksScreenState();
}

class _StudentTasksScreenState extends State<StudentTasksScreen>
    with SingleTickerProviderStateMixin {
  static const _pageSize = 5;

  late final TabController _tabs;
  Future<List<Assignment>>? _assignments;
  Future<List<Notice>>? _notices;
  int _visibleAssignments = _pageSize;
  int _visibleNotices = _pageSize;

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
      _visibleAssignments = _pageSize;
      _visibleNotices = _pageSize;
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Widget _moreButton({
    required bool expanded,
    required VoidCallback onPressed,
  }) => Align(
    alignment: Alignment.centerLeft,
    child: TextButton.icon(
      onPressed: onPressed,
      icon: Icon(expanded ? Icons.expand_less : Icons.expand_more),
      label: Text(expanded ? 'Show less' : 'View more'),
    ),
  );

  Future<void> _openAssignment(Assignment assignment) async {
    final saved = await Navigator.of(context).push<bool>(
      AppPageRoute(
        child: StudentAssignmentScreen(
          repo: widget.repo,
          assignment: assignment,
        ),
      ),
    );
    if (saved == true && mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TabBar(
          controller: _tabs,
          labelColor: AppColors.accent,
          unselectedLabelColor: AppColors.muted,
          indicatorColor: AppColors.accent,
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
                    return const LoadingView(message: 'Loading assignments…');
                  }
                  if (snapshot.hasError) {
                    return ErrorView(snapshot.error, onRetry: _reload);
                  }
                  final all = snapshot.data ?? const <Assignment>[];
                  if (all.isEmpty) {
                    return const EmptyView(
                      'No assignments yet',
                      message: 'New work from your mentor will appear here.',
                      icon: Icons.assignment_outlined,
                    );
                  }
                  final visible = all.take(_visibleAssignments).toList();
                  return RefreshIndicator(
                    onRefresh: () async => _reload(),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                      children: [
                        for (final assignment in visible) ...[
                          Card(
                            child: ListTile(
                              onTap: () => _openAssignment(assignment),
                              leading: const Icon(
                                Icons.assignment_outlined,
                                color: AppColors.ink2,
                              ),
                              title: Text(
                                assignment.title,
                                style: AppTextStyles.body.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                'Due ${Fmt.date(assignment.dueDate)}, '
                                '${assignment.maxMarks} marks',
                              ),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  if (assignment.mySubmission?.marks != null)
                                    Text(
                                      '${assignment.mySubmission!.marks}/${assignment.maxMarks}',
                                      style: AppTextStyles.body.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    )
                                  else
                                    StatusChip.status(
                                      assignment.mySubmission?.status ??
                                          'PENDING',
                                    ),
                                  const Text(
                                    'Open',
                                    style: AppTextStyles.caption,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        if (all.length > _pageSize)
                          _moreButton(
                            expanded: _visibleAssignments >= all.length,
                            onPressed: () => setState(() {
                              _visibleAssignments =
                                  _visibleAssignments >= all.length
                                  ? _pageSize
                                  : (_visibleAssignments + _pageSize).clamp(
                                      _pageSize,
                                      all.length,
                                    );
                            }),
                          ),
                      ],
                    ),
                  );
                },
              ),
              FutureBuilder<List<Notice>>(
                future: _notices,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const LoadingView(message: 'Loading notices…');
                  }
                  if (snapshot.hasError) {
                    return ErrorView(snapshot.error, onRetry: _reload);
                  }
                  final all = snapshot.data ?? const <Notice>[];
                  if (all.isEmpty) {
                    return const EmptyView(
                      'No notices yet',
                      message: 'Announcements from your mentors appear here.',
                      icon: Icons.campaign_outlined,
                    );
                  }
                  final visible = all.take(_visibleNotices).toList();
                  return RefreshIndicator(
                    onRefresh: () async => _reload(),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                      children: [
                        for (final notice in visible) ...[
                          Card(
                            child: ListTile(
                              title: Text(
                                notice.title,
                                style: AppTextStyles.body.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                '${notice.content}\n${notice.author ?? 'EduFlow'}, ${Fmt.relative(notice.createdAt)}',
                                maxLines: 3,
                              ),
                              isThreeLine: true,
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        if (all.length > _pageSize)
                          _moreButton(
                            expanded: _visibleNotices >= all.length,
                            onPressed: () => setState(() {
                              _visibleNotices = _visibleNotices >= all.length
                                  ? _pageSize
                                  : (_visibleNotices + _pageSize).clamp(
                                      _pageSize,
                                      all.length,
                                    );
                            }),
                          ),
                      ],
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
}
