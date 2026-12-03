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
    alignment: Alignment.center,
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
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 0),
          child: Column(
            children: [
              PageHero(
                eyebrow: 'Coursework',
                title: 'Tasks & notices',
                subtitle: 'Your assignments and mentor updates in one place.',
              ),
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(color: AppColors.line),
                ),
                child: TabBar(
                  controller: _tabs,
                  labelColor: Colors.white,
                  unselectedLabelColor: AppColors.muted,
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicator: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  dividerColor: Colors.transparent,
                  tabs: const [
                    Tab(height: 34, text: 'Assignments'),
                    Tab(height: 34, text: 'Notices'),
                  ],
                ),
              ),
            ],
          ),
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
                    color: AppColors.accent,
                    backgroundColor: AppColors.surface,
                    onRefresh: () async => _reload(),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                      children: [
                        for (var i = 0; i < visible.length; i++) ...[
                          Entrance(
                            delay: i.clamp(0, 5) * 40,
                            child: _AssignmentTile(
                              assignment: visible[i],
                              onTap: () => _openAssignment(visible[i]),
                            ),
                          ),
                          if (i != visible.length - 1)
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
                    color: AppColors.accent,
                    backgroundColor: AppColors.surface,
                    onRefresh: () async => _reload(),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                      children: [
                        for (var i = 0; i < visible.length; i++) ...[
                          Entrance(
                            delay: i.clamp(0, 5) * 40,
                            child: _NoticeCard(notice: visible[i]),
                          ),
                          if (i != visible.length - 1)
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

class _AssignmentTile extends StatelessWidget {
  const _AssignmentTile({required this.assignment, required this.onTap});

  final Assignment assignment;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final submission = assignment.mySubmission;
    final graded = submission?.marks != null;
    return SoftCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconBadge(
                icon: Icons.assignment_outlined,
                color: AppColors.chartBlue,
                tint: AppColors.infoSoft,
                size: 42,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      assignment.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyStrong.copyWith(fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      assignment.batchName ?? 'Assignment',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (graded)
                PillTag(
                  '${submission!.marks}/${assignment.maxMarks}',
                  color: AppColors.positive,
                  tint: AppColors.positiveSoft,
                )
              else
                StatusChip.status(submission?.status ?? 'PENDING'),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.schedule_rounded,
                size: 14,
                color: AppColors.muted,
              ),
              const SizedBox(width: 5),
              Text(
                'Due ${Fmt.date(assignment.dueDate)}',
                style: AppTextStyles.caption.copyWith(fontSize: 11.5),
              ),
              const Spacer(),
              Text(
                '${assignment.maxMarks} marks',
                style: AppTextStyles.caption.copyWith(fontSize: 11.5),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                size: 17,
                color: AppColors.accent,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({required this.notice});

  final Notice notice;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconBadge(
                icon: Icons.campaign_outlined,
                color: AppColors.accent,
                tint: AppColors.accentSoft,
                size: 40,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      notice.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyStrong.copyWith(fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${notice.author ?? 'EduFlow'} · '
                      '${Fmt.relative(notice.createdAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Text(
            notice.content,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.body.copyWith(
              fontSize: 12.5,
              color: AppColors.ink2,
            ),
          ),
        ],
      ),
    );
  }
}
