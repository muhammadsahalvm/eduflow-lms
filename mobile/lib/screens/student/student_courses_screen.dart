import 'package:flutter/material.dart';

import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/student_repository.dart';
import 'student_course_detail_screen.dart';

class StudentCoursesScreen extends StatefulWidget {
  const StudentCoursesScreen({super.key, required this.repo});

  final StudentRepository repo;

  @override
  State<StudentCoursesScreen> createState() => _StudentCoursesScreenState();
}

class _StudentCoursesScreenState extends State<StudentCoursesScreen> {
  Future<List<Course>>? _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() => setState(() {
      _future = widget.repo.courses();
    });

  Future<void> _openCourse(Course course) async {
    await Navigator.of(context).push(
      AppPageRoute(
        child: StudentCourseDetailScreen(
          repo: widget.repo,
          courseId: course.id,
        ),
      ),
    );
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Course>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView(message: 'Loading courses…');
        }
        if (snapshot.hasError) {
          return ErrorView(snapshot.error, onRetry: _reload);
        }
        final courses = snapshot.data ?? const <Course>[];
        if (courses.isEmpty) {
          return const EmptyView(
            'No courses yet',
            message: 'Ask your admin to assign a batch to enroll you.',
            icon: Icons.menu_book_outlined,
          );
        }
        return ScreenPadding(
          child: RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.separated(
              itemCount: courses.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final course = courses[index];
                return Card(
                  child: ListTile(
                    onTap: () => _openCourse(course),
                    leading: const Icon(
                      Icons.menu_book_outlined,
                      color: AppColors.ink2,
                    ),
                    title: Text(
                      course.title,
                      style: AppTextStyles.body.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(course.code),
                          const SizedBox(height: 6),
                          ProgressLine(course.percent),
                        ],
                      ),
                    ),
                    isThreeLine: true,
                    trailing: Text(
                      '${course.percent}%',
                      style: AppTextStyles.body.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
