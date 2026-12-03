import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/student_repository.dart';

/// Read-only course detail. Lesson completion is owned by the mentor, so this
/// page never exposes a completion toggle to students.
class StudentCourseDetailScreen extends StatefulWidget {
  const StudentCourseDetailScreen({
    super.key,
    required this.repo,
    required this.courseId,
  });

  final StudentRepository repo;
  final String courseId;

  @override
  State<StudentCourseDetailScreen> createState() =>
      _StudentCourseDetailScreenState();
}

class _StudentCourseDetailScreenState extends State<StudentCourseDetailScreen> {
  Future<Course>? _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() =>
      setState(() {
      _future = widget.repo.course(widget.courseId);
    });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Course'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _reload,
            icon: const Icon(Icons.refresh_outlined),
          ),
        ],
      ),
      body: FutureBuilder<Course>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingView(message: 'Opening course…');
          }
          if (snapshot.hasError) {
            return ErrorView(snapshot.error, onRetry: _reload);
          }
          final course = snapshot.data!;
          return ScreenPadding(
            child: ListView(
              children: [
                PageHero(
                  eyebrow: course.code,
                  title: course.title,
                  subtitle:
                      '${course.percent}% complete · '
                      '${course.completedLessons}/${course.totalLessons} lessons',
                ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ProgressLine(course.percent),
                        const SizedBox(height: AppSpacing.sm),
                        const Text(
                          'Your mentor records lesson completion for your batch.',
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (course.modules.isEmpty)
                  const EmptyView(
                    'No lessons published yet',
                    message: 'Your mentor will add lessons here.',
                    icon: Icons.playlist_play_outlined,
                  )
                else
                  for (final module in course.modules) ...[
                    SectionHeader(module.title),
                    Card(
                      child: Column(
                        children: [
                          for (var i = 0; i < module.lessons.length; i++) ...[
                            if (i > 0) const Divider(height: 1),
                            ListTile(
                              leading: Icon(
                                module.lessons[i].locked
                                    ? Icons.lock_outline
                                    : module.lessons[i].completed
                                        ? Icons.check_circle_outline
                                        : Icons.radio_button_unchecked,
                                color: module.lessons[i].locked
                                    ? AppColors.muted
                                    : module.lessons[i].completed
                                        ? AppColors.positive
                                        : AppColors.lineStrong,
                              ),
                              title: Text(
                                module.lessons[i].title,
                                style: AppTextStyles.body.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: module.lessons[i].locked
                                      ? AppColors.muted
                                      : null,
                                  decoration: module.lessons[i].completed
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                              subtitle: Text(
                                module.lessons[i].locked
                                    ? 'Locked - clear your outstanding fees or ask your administrator.'
                                    : [
                                        module.lessons[i].completed
                                            ? 'Marked complete by your mentor'
                                            : 'Not completed yet',
                                        if (module.lessons[i].duration > 0)
                                          '${module.lessons[i].duration} min',
                                        if (module.lessons[i].videoUrl != null)
                                          'video lesson',
                                      ].join(' · '),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
              ],
            ),
          );
        },
      ),
    );
  }
}
