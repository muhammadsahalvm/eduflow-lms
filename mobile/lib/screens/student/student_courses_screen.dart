import 'package:flutter/material.dart';

import '../../core/feedback.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/student_repository.dart';
import '../shared/course_showcase_card.dart';
import 'student_course_detail_screen.dart';
import 'student_course_preview_screen.dart';

/// The course catalogue. Every available course is listed here, not just the
/// ones the student is already enrolled in.
class StudentCoursesScreen extends StatefulWidget {
  const StudentCoursesScreen({super.key, required this.repo});

  final StudentRepository repo;

  @override
  State<StudentCoursesScreen> createState() => _StudentCoursesScreenState();
}

class _StudentCoursesScreenState extends State<StudentCoursesScreen> {
  Future<List<Course>>? _future;
  final Set<String> _interestedCourses = <String>{};

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() => setState(() {
    _future = widget.repo.exploreCourses();
  });

  Future<void> _openCourse(Course course) async {
    if (course.isEnrolled) {
      await Navigator.of(context).push(
        AppPageRoute(
          child: StudentCourseDetailScreen(
            repo: widget.repo,
            courseId: course.id,
          ),
        ),
      );
    } else {
      await Navigator.of(context).push(
        AppPageRoute(
          child: StudentCoursePreviewScreen(
            repo: widget.repo,
            courseId: course.id,
            initialCourse: course,
          ),
        ),
      );
    }
    if (mounted) _reload();
  }

  Future<void> _expressInterest(Course course) async {
    try {
      final result = await widget.repo.expressCourseInterest(course.id);
      if (!mounted) return;
      setState(() => _interestedCourses.add(course.id));
      AppFeedback.success(
        context,
        result.message ?? 'Your interest has been sent to the admin.',
      );
    } on Object catch (error) {
      if (mounted) AppFeedback.error(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Course>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView(message: 'Loading course catalogue…');
        }
        if (snapshot.hasError) {
          return ErrorView(snapshot.error, onRetry: _reload);
        }

        final courses = snapshot.data ?? const <Course>[];
        final enrolled = courses.where((course) => course.isEnrolled).toList();
        final average = enrolled.isEmpty
            ? 0
            : (enrolled.fold<int>(0, (sum, item) => sum + item.percent) /
                      enrolled.length)
                  .round();

        return ScreenPadding(
          child: RefreshIndicator(
            color: AppColors.accent,
            backgroundColor: AppColors.surface,
            onRefresh: () async => _reload(),
            child: ListView(
              children: [
                Entrance(
                  child: PageHero(
                    eyebrow: 'Course catalogue',
                    title: 'Explore courses',
                    subtitle:
                        'Browse everything EduFlow offers, then tell the admin '
                        'which course interests you.',
                    action: PillTag(
                      '${courses.length} available',
                      icon: Icons.menu_book_outlined,
                    ),
                  ),
                ),
                if (enrolled.isNotEmpty) ...[
                  Entrance(
                    delay: 60,
                    child: SoftCard(
                      gradient: const [Color(0xFFFFFFFF), Color(0xFFFFF4F9)],
                      borderColor: AppColors.pink200,
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 74,
                            height: 74,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                SizedBox(
                                  width: 74,
                                  height: 74,
                                  child: CircularProgressIndicator(
                                    value: average / 100,
                                    strokeWidth: 8,
                                    backgroundColor: AppColors.pink200,
                                    color: AppColors.accent,
                                  ),
                                ),
                                Text(
                                  '$average%',
                                  style: AppTextStyles.bodyStrong.copyWith(
                                    fontSize: 17,
                                    color: AppColors.accentDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 18),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Your learning',
                                  style: AppTextStyles.section,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${enrolled.length} enrolled course'
                                  '${enrolled.length == 1 ? '' : 's'} · '
                                  '$average% overall progress',
                                  style: AppTextStyles.caption,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                SectionHeader(
                  'Featured courses',
                  subtitle: courses.isEmpty
                      ? 'The catalogue is being prepared'
                      : 'All courses currently open for interest',
                  onTap: _reload,
                  actionLabel: 'Refresh',
                ),
                if (courses.isEmpty)
                  const EmptyView(
                    'No courses available yet',
                    message: 'The admin will publish the catalogue soon.',
                    icon: Icons.menu_book_outlined,
                  )
                else
                  for (var i = 0; i < courses.length; i++) ...[
                    Entrance(
                      delay: 80 + (i.clamp(0, 5) * 35),
                      child: CourseShowcaseCard(
                        course: courses[i],
                        interestSent: _interestedCourses.contains(
                          courses[i].id,
                        ),
                        onTap: () => _openCourse(courses[i]),
                        onInterest: courses[i].isEnrolled
                            ? null
                            : () => _expressInterest(courses[i]),
                      ),
                    ),
                    if (i != courses.length - 1)
                      const SizedBox(height: AppSpacing.md),
                  ],
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
        );
      },
    );
  }
}
