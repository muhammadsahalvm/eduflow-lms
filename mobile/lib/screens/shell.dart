import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/brand.dart';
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
  final IconData icon;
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
            Icons.dashboard_outlined,
            AdminHomeScreen(
              user: user,
              repo: repositories.admin,
              onNavigate: _goToSection,
            ),
          ),
          _Tab(
            AppSection.students,
            'Students',
            Icons.school_outlined,
            AdminStudentsScreen(repo: repositories.admin),
          ),
          _Tab(
            AppSection.mentors,
            'Mentors',
            Icons.group_outlined,
            AdminBatchesScreen(repo: repositories.admin, initialTab: 1),
          ),
          _Tab(
            AppSection.batches,
            'Batches',
            Icons.groups_outlined,
            AdminBatchesScreen(
              key: ValueKey('admin-batches-$_batchShellTab'),
              repo: repositories.admin,
              initialTab: _batchShellTab,
            ),
          ),
          _Tab(
            AppSection.profile,
            'Profile',
            Icons.person_outline,
            ProfileScreen(user: user),
          ),
        ];
      case 'MENTOR':
        return [
          _Tab(
            AppSection.overview,
            'Overview',
            Icons.dashboard_outlined,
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
            Icons.groups_outlined,
            MentorBatchesScreen(repo: repositories.mentor),
          ),
          _Tab(
            AppSection.students,
            'Students',
            Icons.school_outlined,
            MentorStudentsScreen(repo: repositories.mentor),
          ),
          _Tab(
            AppSection.attendance,
            'Attendance',
            Icons.fact_check_outlined,
            MentorAttendanceScreen(repo: repositories.mentor),
          ),
          _Tab(
            AppSection.tasks,
            'Tasks',
            Icons.assignment_outlined,
            MentorTasksScreen(
              repo: repositories.mentor,
              refreshToken: _assignmentVersion,
            ),
          ),
          _Tab(
            AppSection.profile,
            'Profile',
            Icons.person_outline,
            ProfileScreen(user: user),
          ),
        ];
      default:
        return [
          _Tab(
            AppSection.overview,
            'Home',
            Icons.home_outlined,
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
            Icons.menu_book_outlined,
            StudentCoursesScreen(repo: repositories.student),
          ),
          _Tab(
            AppSection.tasks,
            'Tasks',
            Icons.assignment_outlined,
            StudentTasksScreen(repo: repositories.student),
          ),
          _Tab(
            AppSection.attendance,
            'Attendance',
            Icons.calendar_month_outlined,
            StudentAttendanceScreen(repo: repositories.student),
          ),
          _Tab(
            AppSection.profile,
            'Profile',
            Icons.person_outline,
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

  @override
  Widget build(BuildContext context) {
    final tabs = _tabsFor(widget.user);
    final safeIndex = _index.clamp(0, tabs.length - 1);
    final showLabels = MediaQuery.sizeOf(context).width >= 720;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        backgroundColor: AppColors.surface,
        leading: const Padding(
          padding: EdgeInsets.only(left: 12),
          child: Center(child: BrandMark(height: 18)),
        ),
        leadingWidth: 68,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tabs[safeIndex].label,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.section,
            ),
            Text(
              'EduFlow, ${_roleLabel(widget.user.role)}',
              style: AppTextStyles.caption,
            ),
          ],
        ),
        actions: [
          if (widget.user.role == 'STUDENT')
            IconButton(
              tooltip: 'Notifications',
              onPressed: _openNotifications,
              icon: const Icon(Icons.notifications_none),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: InkWell(
              onTap: () => _goToSection(AppSection.profile),
              borderRadius: BorderRadius.circular(20),
              child: Avatar(
                widget.user.fullName,
                imageUrl: widget.user.profileImage,
                radius: 18,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: PageView(
          controller: _pageController,
          physics: const NeverScrollableScrollPhysics(),
          onPageChanged: (index) {
            if (index != _index && mounted) setState(() => _index = index);
          },
          children: tabs.map((tab) => tab.child).toList(),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: safeIndex,
        labelBehavior: showLabels
            ? NavigationDestinationLabelBehavior.alwaysShow
            : NavigationDestinationLabelBehavior.onlyShowSelected,
        onDestinationSelected: (index) {
          final section = tabs[index].section;
          _goToSection(section);
        },
        destinations: tabs
            .map(
              (tab) => NavigationDestination(
                icon: Icon(tab.icon),
                selectedIcon: Icon(tab.icon),
                label: tab.label,
              ),
            )
            .toList(),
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
