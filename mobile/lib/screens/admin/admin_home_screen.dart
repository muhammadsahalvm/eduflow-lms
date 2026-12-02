import 'package:flutter/material.dart';

import '../../core/charts.dart';
import '../../core/format.dart';
import '../../core/lucide.dart';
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
        final growth = data.growthValues.length > 1
            ? data.growthValues
            : const <double>[0, 0];
        final growthLabels = data.growthLabels.length == growth.length
            ? data.growthLabels
            : const <String>[];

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
                    subtitle: 'Manage. Monitor. Grow.',
                    action: PillTag(
                      '${data.totalStudents} learners',
                      iconWidget: const AppAnimatedIcon(
                        AppIcons.users,
                        size: 13,
                        color: AppColors.accent,
                        trigger: AnimationTrigger.manual,
                      ),
                    ),
                  ),
                ),
                Entrance(
                  delay: 80,
                  child: GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.32,
                    children: [
                      StatCard(
                        label: 'Total students',
                        value: '${data.totalStudents}',
                        iconWidget: const AppAnimatedIcon(
                          AppIcons.users,
                          size: 20,
                          color: AppColors.accent,
                          trigger: AnimationTrigger.manual,
                        ),
                        onTap: () => _navigate(AppSection.students),
                      ),
                      StatCard(
                        label: 'Mentors',
                        value: '${data.totalMentors}',
                        iconWidget: const AppAnimatedIcon(
                          AppIcons.userCheck,
                          size: 20,
                          color: AppColors.chartPurple,
                          trigger: AnimationTrigger.manual,
                        ),
                        color: AppColors.chartPurple,
                        tint: const Color(0xFFF3E9FE),
                        onTap: () => _navigate(AppSection.mentors),
                      ),
                      StatCard(
                        label: 'Active batches',
                        value: '${data.totalBatches}',
                        iconWidget: const AppAnimatedIcon(
                          AppIcons.layers,
                          size: 20,
                          color: AppColors.chartBlue,
                          trigger: AnimationTrigger.manual,
                        ),
                        color: AppColors.chartBlue,
                        tint: AppColors.infoSoft,
                        onTap: () => _navigate(AppSection.batches),
                      ),
                      StatCard(
                        label: 'Courses',
                        value: '${data.totalCourses}',
                        iconWidget: const AppAnimatedIcon(
                          AppIcons.book,
                          size: 20,
                          color: AppColors.chartOrange,
                          trigger: AnimationTrigger.manual,
                        ),
                        color: AppColors.chartOrange,
                        tint: AppColors.cautionSoft,
                        onTap: () => _navigate(AppSection.courses),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Entrance(
                  delay: 120,
                  child: SoftCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 16,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: MiniStat(
                            'Attendance today',
                            '${data.todayAttendance}',
                            hint: 'records marked',
                          ),
                        ),
                        const _SoftDivider(),
                        Expanded(
                          child: MiniStat(
                            'Submission rate',
                            '${data.submissionRate}%',
                            color: AppColors.accent,
                            hint: 'last 30 days',
                          ),
                        ),
                        const _SoftDivider(),
                        Expanded(
                          child: MiniStat(
                            'Graded',
                            '${data.gradingRate}%',
                            color: AppColors.positive,
                            hint: 'of submissions',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Entrance(
                  delay: 160,
                  child: SoftCard(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Student growth',
                                style: AppTextStyles.section,
                              ),
                            ),
                            const PillTag(
                              'Last 6 months',
                              icon: Icons.calendar_today_outlined,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              Fmt.money(data.totalStudents),
                              style: AppTextStyles.amount.copyWith(
                                fontSize: 32,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 5),
                              child: Text(
                                'total enrolled',
                                style: AppTextStyles.caption,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TrendChart(
                          values: growth,
                          labels: growthLabels,
                          height: 148,
                          badge: data.growthValues.isEmpty
                              ? null
                              : '+${data.growthValues.last.round()} this month',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                const SectionHeader(
                  'Quick actions',
                  subtitle: 'Jump straight into the day-to-day',
                ),
                Entrance(
                  delay: 200,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: QuickActionTile(
                          label: 'Students',
                          iconWidget: const AppAnimatedIcon(
                            AppIcons.users,
                            size: 23,
                            color: AppColors.accent,
                            trigger: AnimationTrigger.manual,
                          ),
                          onTap: () => _navigate(AppSection.students),
                        ),
                      ),
                      Expanded(
                        child: QuickActionTile(
                          label: 'Mentors',
                          iconWidget: const AppAnimatedIcon(
                            AppIcons.userCheck,
                            size: 23,
                            color: AppColors.chartPurple,
                            trigger: AnimationTrigger.manual,
                          ),
                          color: AppColors.chartPurple,
                          tint: const Color(0xFFF3E9FE),
                          onTap: () => _navigate(AppSection.mentors),
                        ),
                      ),
                      Expanded(
                        child: QuickActionTile(
                          label: 'Batches',
                          iconWidget: const AppAnimatedIcon(
                            AppIcons.layers,
                            size: 23,
                            color: AppColors.chartBlue,
                            trigger: AnimationTrigger.manual,
                          ),
                          color: AppColors.chartBlue,
                          tint: AppColors.infoSoft,
                          onTap: () => _navigate(AppSection.batches),
                        ),
                      ),
                      Expanded(
                        child: QuickActionTile(
                          label: 'Courses',
                          iconWidget: const AppAnimatedIcon(
                            AppIcons.book,
                            size: 23,
                            color: AppColors.chartOrange,
                            trigger: AnimationTrigger.manual,
                          ),
                          color: AppColors.chartOrange,
                          tint: AppColors.cautionSoft,
                          onTap: () => _navigate(AppSection.courses),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SectionHeader(
                  'Recent activity',
                  onTap: _reload,
                  actionLabel: 'Refresh',
                ),
                SoftCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: data.activities.isEmpty
                      ? const EmptyView(
                          'No activity yet',
                          message: 'New actions will show up here.',
                          iconWidget: AppAnimatedIcon(
                            AppIcons.clock,
                            size: 17,
                            color: AppColors.accent,
                            trigger: AnimationTrigger.manual,
                          ),
                          compact: true,
                        )
                      : Column(
                          children: [
                            for (
                              var i = 0;
                              i < data.activities.length && i < 5;
                              i++
                            ) ...[
                              if (i > 0) const Divider(height: 1),
                              _ActivityRow(
                                notice: data.activities[i],
                                index: i,
                              ),
                            ],
                          ],
                        ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SectionHeader(
                  'Upcoming assignments',
                  onTap: () => _navigate(AppSection.batches),
                ),
                SoftCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: data.assignments.isEmpty
                      ? const EmptyView(
                          'Nothing due soon',
                          message: 'Scheduled work will appear here.',
                          iconWidget: AppAnimatedIcon(
                            AppIcons.tasks,
                            size: 17,
                            color: AppColors.accent,
                            trigger: AnimationTrigger.manual,
                          ),
                          compact: true,
                        )
                      : Column(
                          children: [
                            for (
                              var i = 0;
                              i < data.assignments.length && i < 3;
                              i++
                            ) ...[
                              if (i > 0) const Divider(height: 1),
                              _NoticeRow(
                                notice: data.assignments[i],
                                icon: Icons.assignment_outlined,
                                tint: AppColors.infoSoft,
                                color: AppColors.chartBlue,
                              ),
                            ],
                          ],
                        ),
                ),
                const SizedBox(height: AppSpacing.lg),
                const SectionHeader('Announcements'),
                SoftCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: data.announcements.isEmpty
                      ? const EmptyView(
                          'No announcements',
                          message: 'Published notices will appear here.',
                          iconWidget: AppAnimatedIcon(
                            AppIcons.bell,
                            size: 17,
                            color: AppColors.accent,
                            trigger: AnimationTrigger.manual,
                          ),
                          compact: true,
                        )
                      : Column(
                          children: [
                            for (
                              var i = 0;
                              i < data.announcements.length && i < 3;
                              i++
                            ) ...[
                              if (i > 0) const Divider(height: 1),
                              _NoticeRow(
                                notice: data.announcements[i],
                                icon: Icons.campaign_outlined,
                                tint: AppColors.accentSoft,
                                color: AppColors.accent,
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

class _SoftDivider extends StatelessWidget {
  const _SoftDivider();

  @override
  Widget build(BuildContext context) => Container(
    width: 1,
    height: 42,
    margin: const EdgeInsets.symmetric(horizontal: 8),
    color: AppColors.line,
  );
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.notice, required this.index});

  final Notice notice;
  final int index;

  static const _icons = [
    Icons.person_add_alt_1_outlined,
    Icons.fact_check_outlined,
    Icons.assignment_turned_in_outlined,
    Icons.groups_outlined,
  ];
  static const _colors = [
    AppColors.chartBlue,
    AppColors.chartMint,
    AppColors.chartPurple,
    AppColors.chartOrange,
  ];
  static const _tints = [
    AppColors.infoSoft,
    AppColors.positiveSoft,
    Color(0xFFF3E9FE),
    AppColors.cautionSoft,
  ];

  @override
  Widget build(BuildContext context) {
    final color = _colors[index % _colors.length];
    return ListTile(
      leading: IconBadge(
        icon: _icons[index % _icons.length],
        color: color,
        tint: _tints[index % _tints.length],
        size: 38,
      ),
      title: Text(
        _prettyAction(notice.title),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.bodyStrong.copyWith(fontSize: 13.5),
      ),
      subtitle: Text(
        notice.content.isEmpty ? 'EduFlow' : notice.content,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.caption.copyWith(fontSize: 11.5),
      ),
      trailing: Text(
        Fmt.relative(notice.createdAt),
        style: AppTextStyles.caption.copyWith(fontSize: 10.5),
      ),
      dense: true,
    );
  }

  static String _prettyAction(String value) {
    if (value.isEmpty) return 'Activity';
    final words = value.replaceAll('_', ' ').toLowerCase().split(' ');
    return words
        .where((word) => word.isNotEmpty)
        .map((word) => word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }
}

class _NoticeRow extends StatelessWidget {
  const _NoticeRow({
    required this.notice,
    required this.icon,
    required this.tint,
    required this.color,
  });

  final Notice notice;
  final IconData icon;
  final Color tint;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: IconBadge(icon: icon, color: color, tint: tint, size: 38),
      title: Text(
        notice.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.bodyStrong.copyWith(fontSize: 13.5),
      ),
      subtitle: Text(
        notice.content,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.caption.copyWith(fontSize: 11.5),
      ),
      trailing: notice.createdAt == null
          ? null
          : Text(
              Fmt.date(notice.createdAt, pattern: 'd MMM'),
              style: AppTextStyles.caption.copyWith(fontSize: 10.5),
            ),
      dense: true,
    );
  }
}
