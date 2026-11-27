import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/admin_repository.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key, required this.user, required this.repo});

  final AuthUser user;
  final AdminRepository repo;

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  Future<AdminDashboard>? _future;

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
    return FutureBuilder<AdminDashboard>(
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
                    'Good day, ${widget.user.firstName}',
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
                    'Here is what is happening across your institute.',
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
                        label: 'Active students',
                        value: '${data.totalStudents}',
                        icon: Icons.school_outlined,
                      ),
                      StatCard(
                        label: 'Mentors',
                        value: '${data.totalMentors}',
                        icon: Icons.front_hand_outlined,
                        color: AppColors.secondary,
                        tint: AppColors.secondaryTint,
                      ),
                      StatCard(
                        label: 'Active batches',
                        value: '${data.totalBatches}',
                        icon: Icons.groups_outlined,
                        color: AppColors.success,
                        tint: AppColors.successTint,
                      ),
                      StatCard(
                        label: 'Courses',
                        value: '${data.totalCourses}',
                        icon: Icons.menu_book_outlined,
                        color: AppColors.warning,
                        tint: AppColors.warningTint,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionHeader('This week'),
                        Column(
                          children: [
                            _MiniRow(
                              '${data.todayAttendance}',
                              'attendance records today',
                            ),
                            const Divider(height: 1),
                            _MiniRow(
                              '${data.submissionRate}%',
                              'assignment submission rate',
                            ),
                            const Divider(height: 1),
                            _MiniRow(
                              '${data.gradingRate}%',
                              'submissions graded',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SectionHeader(
                  'Recent activity',
                  action: TextButton(
                    onPressed: _reload,
                    child: const Text('Refresh'),
                  ),
                ),
                Card(
                  child: _NoticeList(
                    data.activities,
                    empty: 'No activity yet.',
                  ),
                ),
                const SizedBox(height: 20),
                const SectionHeader('Upcoming assignments'),
                Card(
                  child: _NoticeList(
                    data.assignments,
                    empty: 'Nothing due soon.',
                  ),
                ),
                const SizedBox(height: 20),
                const SectionHeader('Announcements'),
                Card(
                  child: _NoticeList(
                    data.announcements,
                    empty: 'No announcements yet.',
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

class _MiniRow extends StatelessWidget {
  const _MiniRow(this.value, this.label);

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AppColors.info,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            label,
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ),
      ],
    ),
  );
}

class _NoticeList extends StatelessWidget {
  const _NoticeList(this.items, {required this.empty});

  final List<Notice> items;
  final String empty;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Text(empty, style: const TextStyle(color: AppColors.muted)),
      );
    }
    return Column(
      children: [
        for (var i = 0; i < items.length; i++)
          Column(
            children: [
              if (i > 0) const Divider(height: 1),
              ListTile(
                leading: const Icon(
                  Icons.remove,
                  size: 16,
                  color: AppColors.muted,
                ),
                title: Text(
                  items[i].title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  '${items[i].content}, ${Fmt.relative(items[i].createdAt)}',
                  maxLines: 2,
                ),
                dense: true,
              ),
            ],
          ),
      ],
    );
  }
}
