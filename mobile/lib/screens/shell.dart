import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/brand.dart';
import '../core/lucide.dart';
import '../core/motion.dart';
import '../core/navigation.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import '../models/models.dart';
import '../repos/admin_repository.dart';
import '../repos/mentor_repository.dart';
import '../repos/student_repository.dart';
import 'admin/admin_batches_screen.dart';
import 'admin/admin_home_screen.dart';
import 'admin/admin_students_screen.dart';
import 'mentor/assignment_detail_screen.dart';
import 'mentor/assignment_editor_screen.dart';
import 'mentor/mentor_attendance_screen.dart';
import 'mentor/mentor_batches_screen.dart';
import 'mentor/mentor_home_screen.dart';
import 'mentor/mentor_students_screen.dart';
import 'mentor/mentor_tasks_screen.dart';
import 'shared/batch_detail_screen.dart';
import 'shared/notifications_sheet.dart';
import 'shared/profile_screen.dart';
import 'student/student_attendance_screen.dart';
import 'student/student_courses_screen.dart';
import 'student/student_fees_screen.dart';
import 'student/student_home_screen.dart';
import 'student/student_tasks_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.user});

  final AuthUser user;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _Tab {
  const _Tab(this.section, this.label, this.icon, this.child);

  final AppSection section;
  final String label;
  final LucideAnimatedIconData icon;
  final Widget child;
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  int _batchShellTab = 0;
  int _notificationVersion = 0;
  int _assignmentVersion = 0;
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToSection(AppSection section) {
    final sections = _sectionsFor(widget.user.role);
    var index = sections.indexOf(section);

    // Admin has no standalone Courses tab; it lives in the Batches workspace.
    if (section == AppSection.courses && widget.user.role == 'ADMIN') {
      _batchShellTab = 2;
      index = sections.indexOf(AppSection.batches);
    }
    if (index < 0) return;

    setState(() {
      _index = index;
      if (section == AppSection.batches && widget.user.role == 'ADMIN') {
        _batchShellTab = 0;
      }
    });
    if (AppMotion.reduced(context)) {
      _pageController.jumpToPage(index);
    } else {
      _pageController.animateToPage(
        index,
        duration: AppMotion.normal,
        curve: AppMotion.curve,
      );
    }
  }

  List<AppSection> _sectionsFor(String role) {
    switch (role) {
      case 'ADMIN':
        return const [
          AppSection.overview,
          AppSection.students,
          AppSection.mentors,
          AppSection.batches,
          AppSection.profile,
        ];
      case 'MENTOR':
        return const [
          AppSection.overview,
          AppSection.batches,
          AppSection.students,
          AppSection.attendance,
          AppSection.tasks,
          AppSection.profile,
        ];
      default:
        return const [
          AppSection.overview,
          AppSection.courses,
          AppSection.tasks,
          AppSection.attendance,
          AppSection.fees,
          AppSection.profile,
        ];
    }
  }

  List<_Tab> _tabsFor(AuthUser user) {
    final repositories = context.read<RepositoriesBundle>();
    switch (user.role) {
      case 'ADMIN':
        return [
          _Tab(
            AppSection.overview,
            'Overview',
            AppIcons.home,
            AdminHomeScreen(
              user: user,
              repo: repositories.admin,
              onNavigate: _goToSection,
            ),
          ),
          _Tab(
            AppSection.students,
            'Students',
            AppIcons.users,
            AdminStudentsScreen(repo: repositories.admin),
          ),
          _Tab(
            AppSection.mentors,
            'Mentors',
            AppIcons.userCheck,
            AdminBatchesScreen(repo: repositories.admin, initialTab: 1),
          ),
          _Tab(
            AppSection.batches,
            'Batches',
            AppIcons.layers,
            AdminBatchesScreen(
              key: ValueKey('admin-batches-$_batchShellTab'),
              repo: repositories.admin,
              initialTab: _batchShellTab,
            ),
          ),
          _Tab(
            AppSection.profile,
            'Profile',
            AppIcons.user,
            ProfileScreen(user: user),
          ),
        ];
      case 'MENTOR':
        return [
          _Tab(
            AppSection.overview,
            'Overview',
            AppIcons.home,
            MentorHomeScreen(
              user: user,
              repo: repositories.mentor,
              onNavigate: _goToSection,
              onOpenBatches: () => _goToSection(AppSection.batches),
              onOpenBatch: _openMentorBatch,
              onOpenAssignment: _openAssignment,
              onNewAssignment: _newAssignment,
            ),
          ),
          _Tab(
            AppSection.batches,
            'Batches',
            AppIcons.layers,
            MentorBatchesScreen(repo: repositories.mentor),
          ),
          _Tab(
            AppSection.students,
            'Students',
            AppIcons.users,
            MentorStudentsScreen(repo: repositories.mentor),
          ),
          _Tab(
            AppSection.attendance,
            'Attendance',
            AppIcons.tasks,
            MentorAttendanceScreen(repo: repositories.mentor),
          ),
          _Tab(
            AppSection.tasks,
            'Tasks',
            AppIcons.tasks,
            MentorTasksScreen(
              repo: repositories.mentor,
              refreshToken: _assignmentVersion,
            ),
          ),
          _Tab(
            AppSection.profile,
            'Profile',
            AppIcons.user,
            ProfileScreen(user: user),
          ),
        ];
      default:
        return [
          _Tab(
            AppSection.overview,
            'Home',
            AppIcons.home,
            StudentHomeScreen(
              user: user,
              repo: repositories.student,
              onNavigate: _goToSection,
              onOpenNotifications: _openNotifications,
              notificationVersion: _notificationVersion,
            ),
          ),
          _Tab(
            AppSection.courses,
            'Courses',
            AppIcons.book,
            StudentCoursesScreen(repo: repositories.student),
          ),
          _Tab(
            AppSection.tasks,
            'Tasks',
            AppIcons.tasks,
            StudentTasksScreen(repo: repositories.student),
          ),
          _Tab(
            AppSection.attendance,
            'Attendance',
            AppIcons.calendar,
            StudentAttendanceScreen(repo: repositories.student),
          ),
          _Tab(
            AppSection.fees,
            'Fees',
            AppIcons.fees,
            StudentFeesScreen(repo: repositories.student),
          ),
          _Tab(
            AppSection.profile,
            'Profile',
            AppIcons.user,
            ProfileScreen(user: user),
          ),
        ];
    }
  }

  Future<void> _openMentorBatch(String batchId) async {
    final repo = context.read<RepositoriesBundle>().mentor;
    final batches = await repo.batches();
    if (!mounted) return;
    final matches = batches.where((batch) => batch.id == batchId).toList();
    final placeholder = matches.isEmpty
        ? BatchRow(
            id: batchId,
            name: 'Batch',
            code: '',
            courseTitle: '',
            status: 'ACTIVE',
            studentCount: 0,
            mentorName: null,
          )
        : matches.first;
    await Navigator.of(context).push(
      AppPageRoute(
        child: BatchDetailScreen(
          batch: placeholder,
          detail: () async {
            final detail = await repo.batchDetail(batchId);
            return detail.copyWith(
              mentorName: detail.mentorName ?? placeholder.mentorName,
            );
          },
        ),
      ),
    );
  }

  Future<void> _openAssignment(Assignment assignment) async {
    await Navigator.of(context).push(
      AppPageRoute(
        child: AssignmentDetailScreen(
          repo: context.read<RepositoriesBundle>().mentor,
          assignment: assignment,
        ),
      ),
    );
  }

  Future<void> _newAssignment() async {
    final saved = await Navigator.of(context).push<bool>(
      AppPageRoute(
        child: AssignmentEditorScreen(
          repo: context.read<RepositoriesBundle>().mentor,
        ),
      ),
    );
    if (saved == true && mounted) {
      setState(() => _assignmentVersion++);
      _goToSection(AppSection.tasks);
    }
  }

  Future<void> _openNotifications() async {
    final repositories = context.read<RepositoriesBundle>();
    await showNotificationsSheet(
      context,
      repo: repositories.student,
      onChanged: () {
        if (mounted) setState(() => _notificationVersion++);
      },
    );
  }

  Future<void> _openAdminNotifications() async {
    final repositories = context.read<RepositoriesBundle>();
    await showNotificationsSheet(
      context,
      repo: repositories.admin,
      onChanged: () {
        if (mounted) setState(() => _notificationVersion++);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabs = _tabsFor(widget.user);
    final safeIndex = _index.clamp(0, tabs.length - 1);

    return Scaffold(
      body: Container(
        color: Colors.white,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _ShellHeader(
                user: widget.user,
                roleLabel: _roleLabel(widget.user.role),
                onNotifications: widget.user.role == 'STUDENT'
                    ? _openNotifications
                    : widget.user.role == 'ADMIN'
                    ? _openAdminNotifications
                    : null,
                onProfile: () => _goToSection(AppSection.profile),
              ),
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (index) {
                    if (index != _index && mounted) {
                      setState(() => _index = index);
                    }
                  },
                  children: tabs.map((tab) => tab.child).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _FloatingNav(
        tabs: tabs,
        index: safeIndex,
        onSelected: (index) => _goToSection(tabs[index].section),
      ),
    );
  }

  String _roleLabel(String role) {
    switch (role) {
      case 'ADMIN':
        return 'Administrator';
      case 'MENTOR':
        return 'Mentor';
      default:
        return 'Student';
    }
  }
}

/// The persistent top bar: brand lockup on the left, actions on the right.
class _ShellHeader extends StatelessWidget {
  const _ShellHeader({
    required this.user,
    required this.roleLabel,
    required this.onProfile,
    this.onNotifications,
  });

  final AuthUser user;
  final String roleLabel;
  final VoidCallback onProfile;
  final VoidCallback? onNotifications;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
      child: Row(
        children: [
          const EduFlowMark(size: 38),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'EduFlow',
                  style: AppTextStyles.title.copyWith(
                    fontSize: 18,
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  roleLabel,
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
          if (onNotifications != null) ...[
            _HeaderAction(
              icon: AppIcons.bell,
              tooltip: 'Notifications',
              onTap: onNotifications!,
            ),
            const SizedBox(width: 10),
          ],
          InkWell(
            onTap: onProfile,
            customBorder: const CircleBorder(),
            child: Avatar(
              user.fullName,
              imageUrl: user.profileImage,
              radius: 20,
              ring: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final LucideAnimatedIconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.line),
          ),
          child: AppAnimatedIcon(
            icon,
            size: 20,
            color: AppColors.ink,
            trigger: AnimationTrigger.manual,
          ),
        ),
      ),
    );
  }
}

/// A floating, rounded navigation bar that sits above the content.
class _FloatingNav extends StatelessWidget {
  const _FloatingNav({
    required this.tabs,
    required this.index,
    required this.onSelected,
  });

  final List<_Tab> tabs;
  final int index;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Container(
          height: 68,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            children: [
              for (var i = 0; i < tabs.length; i++)
                Expanded(
                  child: _NavItem(
                    tab: tabs[i],
                    selected: i == index,
                    onTap: () => onSelected(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatefulWidget {
  const _NavItem({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final _Tab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  final _iconController = LucideAnimatedIconController();

  @override
  void initState() {
    super.initState();
    if (widget.selected) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _play());
    }
  }

  @override
  void didUpdateWidget(_NavItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.selected && widget.selected) _play();
  }

  void _play() {
    if (mounted) _iconController.animate();
  }

  @override
  void dispose() {
    _iconController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final color = selected ? AppColors.accent : AppColors.muted;
    return InkWell(
      onTap: widget.onTap,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedContainer(
            duration: AppMotion.quick,
            curve: AppMotion.curve,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: selected ? AppColors.accentSoft : Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: AppAnimatedIcon(
              widget.tab.icon,
              size: 19,
              color: color,
              trigger: AnimationTrigger.manual,
              controller: _iconController,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            widget.tab.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AppFonts.body,
              fontSize: 9.5,
              height: 1.1,
              letterSpacing: 0.1,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Repositories are created once for the signed-in session and shared by tabs.
class RepositoriesBundle {
  const RepositoriesBundle({
    required this.admin,
    required this.mentor,
    required this.student,
  });

  final AdminRepository admin;
  final MentorRepository mentor;
  final StudentRepository student;
}
