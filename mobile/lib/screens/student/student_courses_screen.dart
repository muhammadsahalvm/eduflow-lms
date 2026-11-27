import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/student_repository.dart';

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

  void _reload() => setState(() => _future = widget.repo.courses());

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Course>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView();
        }
        if (snapshot.hasError) {
          return ErrorView('${snapshot.error}', onRetry: _reload);
        }
        if (snapshot.data!.isEmpty) {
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
              itemCount: snapshot.data!.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final course = snapshot.data![index];
                return Card(
                  child: InkWell(
                    onTap: () => _openCourse(course),
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.infoTint,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.menu_book_outlined,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      course.title,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      course.code,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '${course.percent}%',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          ProgressLine(course.percent),
                          const SizedBox(height: 10),
                          Text(
                            '${course.completedLessons} of ${course.totalLessons} lessons complete',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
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

  Future<void> _openCourse(Course course) async {
    await showDialog(
      context: context,
      builder: (_) => _CourseDialog(repo: widget.repo, courseId: course.id),
    );
    _reload();
  }
}

class _CourseDialog extends StatefulWidget {
  const _CourseDialog({required this.repo, required this.courseId});

  final StudentRepository repo;
  final String courseId;

  @override
  State<_CourseDialog> createState() => _CourseDialogState();
}

class _CourseDialogState extends State<_CourseDialog> {
  Course? _course;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final course = await widget.repo.course(widget.courseId);
      if (mounted) setState(() => _course = course);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  Future<void> _toggle(Lesson lesson) async {
    final course = _course;
    if (course == null) return;
    try {
      await widget.repo.markLesson(lesson.id, completed: !lesson.completed);
      setState(() {
        _course = Course(
          id: course.id,
          title: course.title,
          code: course.code,
          color: course.color,
          description: course.description,
          completedLessons:
              course.completedLessons + (lesson.completed ? -1 : 1),
          totalLessons: course.totalLessons,
          modules: course.modules
              .map(
                (module) => CourseModule(
                  id: module.id,
                  title: module.title,
                  lessons: module.lessons
                      .map(
                        (item) => item.id == lesson.id
                            ? Lesson(
                                id: item.id,
                                title: item.title,
                                description: item.description,
                                duration: item.duration,
                                completed: !item.completed,
                                progressPercent: item.completed ? 0 : 100,
                                videoUrl: item.videoUrl,
                                attachmentUrl: item.attachmentUrl,
                                attachmentName: item.attachmentName,
                              )
                            : item,
                      )
                      .toList(),
                ),
              )
              .toList(),
        );
      });
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final course = _course;
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 720),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      course?.title ?? 'Course',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            if (course != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LinearProgressIndicator(
                      value: course.percent / 100,
                      minHeight: 8,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${course.percent}% complete, ${course.completedLessons}/${course.totalLessons} lessons',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: _error != null
                  ? ErrorView(_error!, onRetry: _load)
                  : course == null
                  ? const LoadingView()
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                      children: [
                        for (final module in course.modules) ...[
                          Text(
                            module.title,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...module.lessons.map(
                            (lesson) => Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: Checkbox(
                                  value: lesson.completed,
                                  onChanged: (_) => _toggle(lesson),
                                ),
                                title: Text(
                                  lesson.title,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    decoration: lesson.completed
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                                subtitle: Text(
                                  [
                                    if (lesson.duration > 0)
                                      '${lesson.duration} min',
                                    if (lesson.videoUrl != null) 'video lesson',
                                    if (lesson.attachmentName != null)
                                      lesson.attachmentName,
                                  ].join(', '),
                                  style: const TextStyle(fontSize: 11),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (course.modules.isEmpty)
                          const EmptyView(
                            'No lessons published yet',
                            icon: Icons.playlist_play_outlined,
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
