import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/navigation.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/mentor_repository.dart';

class MentorHomeScreen extends StatefulWidget {
  const MentorHomeScreen({
    super.key,
    required this.user,
    required this.repo,
    this.onNavigate,
    this.onOpenBatches,
    this.onOpenBatch,
    this.onOpenAssignment,
    this.onNewAssignment,
  });

  final AuthUser user;
  final MentorRepository repo;
  final void Function(AppSection)? onNavigate;
  final VoidCallback? onOpenBatches;
  final void Function(String batchId)? onOpenBatch;
  final void Function(Assignment assignment)? onOpenAssignment;
  final VoidCallback? onNewAssignment;

  @override
  State<MentorHomeScreen> createState() => _MentorHomeScreenState();
}

class _MentorHomeScreenState extends State<MentorHomeScreen> {
  Future<MentorDashboard>? _future;

  @override
  void initState() {
    super.initState();
    _future = widget.repo.dashboard();
  }

  void _reload() => setState(() {
      _future = widget.repo.dashboard();
    });

  void _go(AppSection section) => widget.onNavigate?.call(section);

  Future<void> _refresh() async {
    final future = widget.repo.dashboard();
    setState(() {
      _future = future;
    });
    try {
      await future;
    } on Object {
      // FutureBuilder renders the error; the refresh gesture is complete.
    }
  }

  void _openBatch(String batchId) => widget.onOpenBatch?.call(batchId);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<MentorDashboard>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView(message: 'Preparing your hub…');
        }
        if (snapshot.hasError) {
          return ErrorView(snapshot.error, onRetry: _reload);
        }
        final data = snapshot.data!;
        final assignments = data.assignments.take(3).toList();
        final announcements = data.announcements.take(2).toList();
        return RefreshIndicator(
          color: AppColors.accent,
          backgroundColor: AppColors.surface,
          onRefresh: _refresh,
          child: ScreenPadding(
            child: ListView(
              children: [
                Entrance(
                  child: PageHero(
                    eyebrow: 'Mentor workspace',
                    title: 'Mentor hub, ${widget.user.firstName}',
                    subtitle: 'Your batches, learners and pending work.',
                  ),
                ),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.45,
                  children: [
                    StatCard(
                      label: 'Batches',
                      value: '${data.stats['batches'] ?? 0}',
                      icon: Icons.groups_outlined,
                      onTap:
                          widget.onOpenBatches ?? () => _go(AppSection.batches),
                    ),
                    StatCard(
                      label: 'Students',
                      value: '${data.stats['totalStudents'] ?? 0}',
                      icon: Icons.school_outlined,
                      onTap: () => _go(AppSection.students),
                    ),
                    StatCard(
                      label: 'Attendance today',
                      value: '${data.stats['todayAttendanceMarked'] ?? 0}',
                      icon: Icons.fact_check_outlined,
                      onTap: () => _go(AppSection.attendance),
                    ),
                    StatCard(
                      label: 'Pending reviews',
                      value: '${data.stats['pendingReviews'] ?? 0}',
                      icon: Icons.rate_review_outlined,
                      onTap: () => _go(AppSection.tasks),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                SectionHeader(
                  "Today's classes",
                  subtitle: 'Your scheduled batches for today',
                ),
                Card(
                  child: data.todayClasses.isEmpty
                      ? const EmptyView(
                          'No classes scheduled today',
                          icon: Icons.event_available_outlined,
                          compact: true,
                        )
                      : Column(
                          children: [
                            for (
                              var i = 0;
                              i < data.todayClasses.length;
                              i++
                            ) ...[
                              if (i > 0) const Divider(height: 1),
                              ClassSlotCard(
                                label: "Today's class",
                                slot: data.todayClasses[i],
                                onTap: () =>
                                    _openBatch(data.todayClasses[i].batchId),
                              ),
                            ],
                          ],
                        ),
                ),
                if (data.nextBatch != null) ...[
                  const SizedBox(height: 10),
                  ClassSlotCard(
                    label: 'Next class',
                    slot: data.nextBatch!,
                    onTap: () => _openBatch(data.nextBatch!.batchId),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                SectionHeader(
                  'Batch progress',
                  onTap: widget.onOpenBatches,
                  actionLabel: 'View batches',
                ),
                Card(
                  child: data.progress.isEmpty
                      ? const EmptyView(
                          'No batches assigned',
                          icon: Icons.groups_outlined,
                          compact: true,
                        )
                      : Column(
                          children: [
                            for (var i = 0; i < data.progress.length; i++) ...[
                              if (i > 0) const Divider(height: 1),
                              ListTile(
                                onTap: () {
                                  final batch = data.batches.where(
                                    (item) =>
                                        item.name == data.progress[i].title,
                                  );
                                  if (batch.isNotEmpty) {
                                    _openBatch(batch.first.id);
                                  } else {
                                    widget.onOpenBatches?.call();
                                  }
                                },
                                title: Text(
                                  data.progress[i].title,
                                  style: AppTextStyles.body.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: ProgressLine(data.progress[i].percent),
                                ),
                                trailing: Text(
                                  '${data.progress[i].percent}%',
                                  style: AppTextStyles.body.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SectionHeader(
                  'Upcoming assignments',
                  action: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.onNewAssignment != null)
                        TextButton.icon(
                          onPressed: widget.onNewAssignment,
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('New'),
                        ),
                      TextButton(
                        onPressed: () => _go(AppSection.tasks),
                        child: const Text('View all'),
                      ),
                    ],
                  ),
                ),
                Card(
                  child: assignments.isEmpty
                      ? const EmptyView(
                          'Nothing due soon',
                          message: 'Publish an assignment when you are ready.',
                          icon: Icons.assignment_outlined,
                          compact: true,
                        )
                      : Column(
                          children: [
                            for (var i = 0; i < assignments.length; i++) ...[
                              if (i > 0) const Divider(height: 1),
                              ListTile(
                                onTap: () => widget.onOpenAssignment?.call(
                                  assignments[i],
                                ),
                                title: Text(
                                  assignments[i].title,
                                  style: AppTextStyles.body.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  '${assignments[i].batchName ?? ''}, due ${Fmt.date(assignments[i].dueDate)}',
                                ),
                                trailing: Chip(
                                  label: Text(
                                    '${assignments[i].submissionCount ?? 0} submitted',
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SectionHeader(
                  'Announcements',
                  onTap: () => _go(AppSection.tasks),
                  actionLabel: 'View all',
                ),
                Card(
                  child: announcements.isEmpty
                      ? const EmptyView(
                          'No announcements',
                          icon: Icons.campaign_outlined,
                          compact: true,
                        )
                      : Column(
                          children: [
                            for (var i = 0; i < announcements.length; i++) ...[
                              if (i > 0) const Divider(height: 1),
                              ListTile(
                                dense: true,
                                title: Text(
                                  announcements[i].title,
                                  style: AppTextStyles.body.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  announcements[i].content,
                                  maxLines: 2,
                                ),
                              ),
                            ],
                          ],
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
