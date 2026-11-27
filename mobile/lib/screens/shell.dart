import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/brand.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import '../models/models.dart';
import '../repos/admin_repository.dart';
import '../repos/mentor_repository.dart';
import '../repos/student_repository.dart';
import 'admin/admin_batches_screen.dart';
import 'admin/admin_home_screen.dart';
import 'admin/admin_students_screen.dart';
import 'mentor/mentor_attendance_screen.dart';
import 'mentor/mentor_home_screen.dart';
import 'mentor/mentor_students_screen.dart';
import 'mentor/mentor_tasks_screen.dart';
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
  const _Tab(this.label, this.icon, this.child);

  final String label;
  final IconData icon;
  final Widget child;
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  List<_Tab> _tabsFor(AuthUser user) {
    final repositories = context.read<RepositoriesBundle>();
    switch (user.role) {
      case 'ADMIN':
        return [
          _Tab(
            'Overview',
            Icons.dashboard_outlined,
            AdminHomeScreen(user: user, repo: repositories.admin),
          ),
          _Tab(
            'Students',
            Icons.school_outlined,
            AdminStudentsScreen(repo: repositories.admin),
          ),
          _Tab(
            'Mentors',
            Icons.group_outlined,
            AdminBatchesScreen(repo: repositories.admin),
          ),
          _Tab(
            'Batches',
            Icons.groups_outlined,
            AdminBatchesScreen(repo: repositories.admin, initialTab: 1),
          ),
          _Tab('Profile', Icons.person_outline, ProfileScreen(user: user)),
        ];
      case 'MENTOR':
        return [
          _Tab(
            'Overview',
            Icons.dashboard_outlined,
            MentorHomeScreen(user: user, repo: repositories.mentor),
          ),
          _Tab(
            'Students',
            Icons.school_outlined,
            MentorStudentsScreen(repo: repositories.mentor),
          ),
          _Tab(
            'Attendance',
            Icons.fact_check_outlined,
            MentorAttendanceScreen(repo: repositories.mentor),
          ),
          _Tab(
            'Tasks',
            Icons.assignment_outlined,
            MentorTasksScreen(repo: repositories.mentor),
          ),
          _Tab('Profile', Icons.person_outline, ProfileScreen(user: user)),
        ];
      default:
        return [
          _Tab(
            'Home',
            Icons.home_outlined,
            StudentHomeScreen(user: user, repo: repositories.student),
          ),
          _Tab(
            'Courses',
            Icons.menu_book_outlined,
            StudentCoursesScreen(repo: repositories.student),
          ),
          _Tab(
            'Tasks',
            Icons.assignment_outlined,
            StudentTasksScreen(repo: repositories.student),
          ),
          _Tab(
            'Attendance',
            Icons.calendar_month_outlined,
            StudentAttendanceScreen(repo: repositories.student),
          ),
          _Tab('Profile', Icons.person_outline, ProfileScreen(user: user)),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabs = _tabsFor(widget.user);
    final safeIndex = _index.clamp(0, tabs.length - 1);
    final session = context.watch<Session>();

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 60,
        leading: const Padding(
          padding: EdgeInsets.only(left: 12),
          child: Center(child: BrandMark(height: 18)),
        ),
        leadingWidth: 68,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 22,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.25),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: Text(
                  tabs[safeIndex].label,
                  key: ValueKey(safeIndex),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            Text(
              'EduFlow, ${_roleLabel(widget.user.role)}',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w400,
                color: AppColors.muted,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Avatar(
              widget.user.fullName,
              imageUrl: widget.user.profileImage,
              radius: 18,
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: IndexedStack(
          index: safeIndex,
          children: tabs.map((tab) => tab.child).toList(),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: safeIndex,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: tabs
            .map(
              (tab) =>
                  NavigationDestination(icon: Icon(tab.icon), label: tab.label),
            )
            .toList(),
      ),
      floatingActionButton: session.error != null
          ? FloatingActionButton.extended(
              onPressed: () => context.read<Session>().reloadUser(),
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            )
          : null,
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
