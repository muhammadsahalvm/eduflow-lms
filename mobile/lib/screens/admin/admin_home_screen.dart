import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/navigation.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/admin_repository.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({
    super.key,
    required this.user,
    required this.repo,
    this.onNavigate,
  });

  final AuthUser user;
  final AdminRepository repo;
  final void Function(AppSection)? onNavigate;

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

  void _reload() => setState(() {
      _future = widget.repo.dashboard();
    });

  void _navigate(AppSection section) => widget.onNavigate?.call(section);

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

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AdminDashboard>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView();
        }
        if (snapshot.hasError) {
          return ErrorView(snapshot.error, onRetry: _reload);
        }
        final data = snapshot.data!;
        return RefreshIndicator(
          color: AppColors.accent,
          backgroundColor: AppColors.surface,
          onRefresh: _refresh,
          child: ScreenPadding(
            child: ListView(
              children: [
                Entrance(
                  child: PageHero(
                    eyebrow: 'Admin workspace',
                    title: 'Good day, ${widget.user.firstName}',
                    subtitle:
                        'Here is what is happening across your institute.',
                  ),
                ),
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
                        onTap: () => _navigate(AppSection.students),
                      ),
                      StatCard(
                        label: 'Mentors',
                        value: '${data.totalMentors}',
                        icon: Icons.front_hand_outlined,
                        color: AppColors.secondary,
                        tint: AppColors.secondaryTint,
                        onTap: () => _navigate(AppSection.mentors),
                      ),
                      StatCard(
                        label: 'Active batches',
                        value: '${data.totalBatches}',
                        icon: Icons.groups_outlined,
                        color: AppColors.success,
                        tint: AppColors.successTint,
                        onTap: () => _navigate(AppSection.batches),
                      ),
                      StatCard(
                        label: 'Courses',
                        value: '${data.totalCourses}',
                        icon: Icons.menu_book_outlined,
                        color: AppColors.warning,
                        tint: AppColors.warningTint,
                        onTap: () => _navigate(AppSection.courses),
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
                SectionHeader('Recent activity', onTap: _reload),
                Card(
                  child: _NoticeList(
                    data.activities.take(4).toList(),
                    empty: 'No activity yet.',
                  ),
                ),
                const SizedBox(height: 20),
                const SectionHeader('Upcoming assignments'),
                Card(
                  child: _NoticeList(
                    data.assignments.take(3).toList(),
                    empty: 'Nothing due soon.',
                  ),
                ),
                const SizedBox(height: 20),
                const SectionHeader('Announcements'),
                Card(
                  child: _NoticeList(
                    data.announcements.take(3).toList(),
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
            color: AppColors.ink,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            label,
            textAlign: TextAlign.right,
            style: AppTextStyles.caption,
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
        child: Text(empty, style: AppTextStyles.caption),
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
