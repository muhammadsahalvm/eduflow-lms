import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/mentor_repository.dart';

class MentorHomeScreen extends StatefulWidget {
  const MentorHomeScreen({super.key, required this.user, required this.repo});

  final AuthUser user;
  final MentorRepository repo;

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

  void _reload() => setState(() => _future = widget.repo.dashboard());

  Future<void> _refresh() async {
    final future = widget.repo.dashboard();
    setState(() => _future = future);
    try {
      await future;
    } on Object {
      // FutureBuilder renders the error; the refresh gesture is complete.
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<MentorDashboard>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView();
        }
        if (snapshot.hasError) {
          return ErrorView('${snapshot.error}', onRetry: _reload);
        }
        final data = snapshot.data!;
        return RefreshIndicator(
          color: AppColors.accent,
          backgroundColor: AppColors.paper2,
          onRefresh: _refresh,
          child: ScreenPadding(
            child: ListView(
              children: [
                Entrance(
                  child: Text(
                    'Mentor hub, ${widget.user.firstName}',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Entrance(
                  delay: 60,
                  child: const Text(
                    'Your batches, learners and pending work.',
                    style: TextStyle(fontSize: 13, color: AppColors.muted),
                  ),
                ),
                const SizedBox(height: 20),
                Entrance(
                  delay: 120,
                  child: GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.35,
                    children: [
                      StatCard(
                        label: 'Batches',
                        value: '${data.stats['batches'] ?? 0}',
                        icon: Icons.groups_outlined,
                      ),
                      StatCard(
                        label: 'Students',
                        value: '${data.stats['totalStudents'] ?? 0}',
                        icon: Icons.school_outlined,
                        color: AppColors.secondary,
                        tint: AppColors.secondaryTint,
                      ),
                      StatCard(
                        label: 'Attendance today',
                        value: '${data.stats['todayAttendanceMarked'] ?? 0}',
                        icon: Icons.fact_check_outlined,
                        color: AppColors.success,
                        tint: AppColors.successTint,
                      ),
                      StatCard(
                        label: 'Pending reviews',
                        value: '${data.stats['pendingReviews'] ?? 0}',
                        icon: Icons.rate_review_outlined,
                        color: AppColors.warning,
                        tint: AppColors.warningTint,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const SectionHeader('Batch progress'),
                Card(
                  child: data.progress.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(20),
                          child: Text(
                            'No batches assigned.',
                            style: TextStyle(color: AppColors.muted),
                          ),
                        )
                      : Column(
                          children: [
                            for (var i = 0; i < data.progress.length; i++)
                              Column(
                                children: [
                                  if (i > 0) const Divider(height: 1),
                                  Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                data.progress[i].title,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              '${data.progress[i].percent}%',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.primaryDark,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        ProgressLine(data.progress[i].percent),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                ),
                const SizedBox(height: 20),
                SectionHeader(
                  'Upcoming assignments',
                  action: TextButton(
                    onPressed: _reload,
                    child: const Text('Refresh'),
                  ),
                ),
                Card(
                  child: data.assignments.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(20),
                          child: Text(
                            'Nothing due soon.',
                            style: TextStyle(color: AppColors.muted),
                          ),
                        )
                      : Column(
                          children: data.assignments
                              .map(
                                (assignment) => ListTile(
                                  title: Text(
                                    assignment.title,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${assignment.batchName ?? ''}, due ${Fmt.date(assignment.dueDate)}',
                                  ),
                                  trailing: Chip(
                                    label: Text(
                                      '${assignment.submissionCount ?? 0} submitted',
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                ),
                const SizedBox(height: 20),
                const SectionHeader('Announcements'),
                Card(
                  child: data.announcements.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(20),
                          child: Text(
                            'No announcements.',
                            style: TextStyle(color: AppColors.muted),
                          ),
                        )
                      : Column(
                          children: data.announcements
                              .map(
                                (notice) => ListTile(
                                  title: Text(
                                    notice.title,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(notice.content, maxLines: 2),
                                ),
                              )
                              .toList(),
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
