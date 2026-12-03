import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/lucide.dart';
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

  void _reload() => setState(() {
    _future = widget.repo.course(widget.courseId);
  });

  Future<void> _openLink(String url) async {
    final absolute = widget.repo.mediaUrl(url);
    final uri = Uri.tryParse(absolute);
    if (uri == null) return;
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not open $absolute')));
    }
  }

  Future<void> _openLesson(Lesson lesson) async {
    if (lesson.locked) return;
    if (lesson.videoUrl == null && lesson.attachmentUrl == null) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(lesson.title),
          content: const Text(
            'Your mentor has not added a video or file to this lesson yet.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        ),
      );
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  lesson.title,
                  style: AppTextStyles.bodyStrong.copyWith(fontSize: 15),
                ),
              ),
            ),
            if (lesson.videoUrl != null)
              ListTile(
                leading: const AppAnimatedIcon(
                  AppIcons.play,
                  size: 22,
                  color: AppColors.accent,
                  trigger: AnimationTrigger.manual,
                ),
                title: const Text('Watch lesson video'),
                subtitle: Text(
                  lesson.videoProvider == 'GOOGLE_DRIVE'
                      ? 'Opens the Google Drive player'
                      : lesson.videoProvider == 'YOUTUBE'
                      ? 'Opens YouTube'
                      : 'Opens the video',
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _openLink(lesson.videoUrl!);
                },
              ),
            if (lesson.attachmentUrl != null)
              ListTile(
                leading: const AppAnimatedIcon(
                  AppIcons.file,
                  size: 22,
                  color: AppColors.accent,
                  trigger: AnimationTrigger.manual,
                ),
                title: Text(lesson.attachmentName ?? 'Open attachment'),
                subtitle: const Text('Lesson file'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _openLink(lesson.attachmentUrl!);
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlushBackground(
        child: SafeArea(
          child: FutureBuilder<Course>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LoadingView(message: 'Opening course…');
              }
              if (snapshot.hasError) {
                return ErrorView(snapshot.error, onRetry: _reload);
              }
              final course = snapshot.data!;
              return Column(
                children: [
                  _DetailBar(
                    title: 'Course',
                    onBack: () => Navigator.of(context).maybePop(),
                    onRefresh: _reload,
                  ),
                  Expanded(
                    child: ScreenPadding(
                      child: ListView(
                        children: [
                          _CourseHero(course: course),
                          const SizedBox(height: AppSpacing.lg),
                          if (course.modules.isEmpty)
                            const EmptyView(
                              'No lessons published yet',
                              message: 'Your mentor will add lessons here.',
                              icon: Icons.playlist_play_outlined,
                            )
                          else
                            for (var m = 0; m < course.modules.length; m++) ...[
                              SectionHeader(
                                course.modules[m].title,
                                subtitle: course.modules[m].isCareerStage
                                    ? 'Career stage · ${course.modules[m].lessons.length} lessons'
                                    : '${course.modules[m].lessons.length} lessons',
                              ),
                              SoftCard(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
                                child: Column(
                                  children: [
                                    for (
                                      var i = 0;
                                      i < course.modules[m].lessons.length;
                                      i++
                                    ) ...[
                                      if (i > 0) const Divider(height: 1),
                                      _LessonRow(
                                        lesson: course.modules[m].lessons[i],
                                        onTap: () => _openLesson(
                                          course.modules[m].lessons[i],
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                            ],
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _DetailBar extends StatelessWidget {
  const _DetailBar({
    required this.title,
    required this.onBack,
    required this.onRefresh,
  });

  final String title;
  final VoidCallback onBack;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 14, 2),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          Expanded(
            child: Text(
              title,
              style: AppTextStyles.section.copyWith(fontSize: 16),
            ),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh_outlined),
          ),
        ],
      ),
    );
  }
}

class _CourseHero extends StatelessWidget {
  const _CourseHero({required this.course});

  final Course course;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.accent, AppColors.accent2],
        ),
        borderRadius: BorderRadius.circular(AppRadius.hero),
        boxShadow: AppShadows.lifted,
      ),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            top: -40,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  course.code.isEmpty ? 'COURSE' : course.code.toUpperCase(),
                  style: const TextStyle(
                    fontFamily: AppFonts.display,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                course.title,
                style: AppTextStyles.title.copyWith(
                  color: Colors.white,
                  fontSize: 22,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${course.completedLessons}/${course.totalLessons} lessons complete',
                style: AppTextStyles.caption.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: LinearProgressIndicator(
                  value: (course.percent.clamp(0, 100)) / 100,
                  minHeight: 8,
                  backgroundColor: Colors.white.withValues(alpha: 0.24),
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Your mentor records lesson completion for your batch.',
                style: AppTextStyles.caption.copyWith(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LessonRow extends StatelessWidget {
  const _LessonRow({required this.lesson, required this.onTap});

  final Lesson lesson;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final playable =
        !lesson.locked &&
        (lesson.videoUrl != null || lesson.attachmentUrl != null);
    final color = lesson.locked
        ? AppColors.muted
        : lesson.completed
        ? AppColors.positive
        : AppColors.accent;
    final tint = lesson.locked
        ? AppColors.neutralSoft
        : lesson.completed
        ? AppColors.positiveSoft
        : AppColors.accentSoft;
    final iconWidget = AppAnimatedIcon(
      lesson.locked
          ? AppIcons.lock
          : lesson.completed
          ? AppIcons.check
          : playable
          ? AppIcons.play
          : AppIcons.file,
      size: 18,
      color: color,
      trigger: AnimationTrigger.manual,
    );

    return ListTile(
      onTap: lesson.locked ? null : onTap,
      leading: IconBadge(
        iconWidget: iconWidget,
        color: color,
        tint: tint,
        size: 36,
      ),
      title: Text(
        lesson.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.bodyStrong.copyWith(
          fontSize: 13,
          color: lesson.locked ? AppColors.muted : AppColors.ink,
          decoration: lesson.completed ? TextDecoration.lineThrough : null,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(
          lesson.locked
              ? 'Locked — clear outstanding fees or ask your administrator.'
              : [
                  lesson.completed
                      ? 'Marked complete by your mentor'
                      : 'Not completed yet',
                  if (lesson.duration > 0) '${lesson.duration} min',
                  if (lesson.videoUrl != null) 'video lesson',
                  if (lesson.attachmentUrl != null) 'file attached',
                ].join(' · '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.caption.copyWith(fontSize: 11),
        ),
      ),
      trailing: lesson.locked
          ? null
          : AppAnimatedIcon(
              lesson.completed ? AppIcons.check : AppIcons.chevronRight,
              size: 18,
              color: color,
              trigger: AnimationTrigger.manual,
            ),
      dense: true,
    );
  }
}
