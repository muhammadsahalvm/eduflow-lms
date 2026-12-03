import 'package:flutter/material.dart';

import '../../core/feedback.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/student_repository.dart';
import 'student_course_detail_screen.dart';

/// Catalogue-style preview for courses the student is not enrolled in yet.
/// Lesson media is intentionally hidden; the student can explore the outline
/// and send an interest notification to the admin.
class StudentCoursePreviewScreen extends StatefulWidget {
  const StudentCoursePreviewScreen({
    super.key,
    required this.repo,
    required this.courseId,
    this.initialCourse,
  });

  final StudentRepository repo;
  final String courseId;
  final Course? initialCourse;

  @override
  State<StudentCoursePreviewScreen> createState() =>
      _StudentCoursePreviewScreenState();
}

class _StudentCoursePreviewScreenState extends State<StudentCoursePreviewScreen> {
  Future<Course>? _future;
  bool _sending = false;
  bool _interestSent = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() => setState(() {
    _future = widget.repo.coursePreview(widget.courseId);
  });

  Future<void> _expressInterest(Course course) async {
    if (_sending || _interestSent) return;
    setState(() => _sending = true);
    try {
      final result = await widget.repo.expressCourseInterest(course.id);
      if (!mounted) return;
      setState(() => _interestSent = true);
      AppFeedback.success(
        context,
        result.message ?? 'Your interest has been sent to the admin.',
      );
    } on Object catch (error) {
      if (mounted) AppFeedback.error(context, error);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _continueLearning() async {
    await Navigator.of(context).push(
      AppPageRoute(
        child: StudentCourseDetailScreen(
          repo: widget.repo,
          courseId: widget.courseId,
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
                return const LoadingView(message: 'Loading course preview…');
              }
              if (snapshot.hasError) {
                return ErrorView(snapshot.error, onRetry: _reload);
              }
              final course = snapshot.data!;
              final accent = _courseColor(course.color);

              return Column(
                children: [
                  _PreviewBar(
                    onBack: () => Navigator.of(context).maybePop(),
                    onRefresh: _reload,
                  ),
                  Expanded(
                    child: ScreenPadding(
                      child: ListView(
                        children: [
                          _PreviewHero(course: course, accent: accent),
                          const SizedBox(height: AppSpacing.lg),
                          Text(course.title, style: AppTextStyles.heading),
                          const SizedBox(height: 6),
                          Text(
                            course.summary,
                            style: AppTextStyles.body.copyWith(
                              fontSize: 13,
                              color: AppColors.ink2,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              PillTag(
                                '${course.moduleCount} modules',
                                color: accent,
                                tint: _tint(accent),
                                icon: Icons.layers_outlined,
                              ),
                              PillTag(
                                '${course.totalLessons} lessons',
                                color: AppColors.chartBlue,
                                tint: AppColors.infoSoft,
                                icon: Icons.playlist_play_rounded,
                              ),
                              if (course.enrolledStudents > 0)
                                PillTag(
                                  '${course.enrolledStudents} enrolled',
                                  color: AppColors.positive,
                                  tint: AppColors.positiveSoft,
                                  icon: Icons.people_alt_outlined,
                                ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          SectionHeader(
                            'Course outline',
                            subtitle: course.modules.isEmpty
                                ? 'Lessons are being prepared'
                                : '${course.moduleCount} modules · '
                                      '${course.totalLessons} lessons',
                          ),
                          if (course.modules.isEmpty)
                            const EmptyView(
                              'No lessons published yet',
                              message: 'The admin will publish the outline soon.',
                              icon: Icons.playlist_play_outlined,
                            )
                          else
                            for (final module in course.modules) ...[
                              SectionHeader(
                                module.title,
                                subtitle: '${module.lessons.length} lessons',
                              ),
                              SoftCard(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
                                child: Column(
                                  children: [
                                    for (var i = 0; i < module.lessons.length; i++) ...[
                                      if (i > 0) const Divider(height: 1),
                                      _PreviewLessonRow(
                                        lesson: module.lessons[i],
                                        locked: !course.isEnrolled,
                                        accent: accent,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                            ],
                          const SizedBox(height: AppSpacing.sm),
                          if (course.isEnrolled)
                            _CtaButton(
                              label: 'Continue learning',
                              icon: Icons.arrow_forward_rounded,
                              color: accent,
                              onTap: _continueLearning,
                            )
                          else if (_interestSent)
                            _InterestSentCard(accent: accent)
                          else
                            _CtaButton(
                              label: _sending ? 'Sending…' : "I'm interested",
                              icon: Icons.favorite_border_rounded,
                              color: accent,
                              busy: _sending,
                              onTap: _sending
                                  ? null
                                  : () => _expressInterest(course),
                            ),
                          if (!course.isEnrolled && !_interestSent) ...[
                            const SizedBox(height: 8),
                            Text(
                              'This sends a notification to the admin so they '
                              'can follow up about enrollment.',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.caption.copyWith(
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.xl),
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

class _PreviewBar extends StatelessWidget {
  const _PreviewBar({required this.onBack, required this.onRefresh});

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
              'Course preview',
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

class _PreviewHero extends StatelessWidget {
  const _PreviewHero({required this.course, required this.accent});

  final Course course;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final image = _previewImage(course);
    return Container(
      height: 190,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.hero),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [accent, Color.lerp(accent, Colors.black, 0.42) ?? accent],
        ),
        boxShadow: AppShadows.lifted,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.hero),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (image != null)
              Image.network(
                image,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox.shrink(),
              ),
            const _HeroCircles(),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.04),
                    Colors.black.withValues(alpha: 0.62),
                  ],
                  stops: const [0.3, 1],
                ),
              ),
            ),
            Positioned(
              left: 16,
              top: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.34),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.3),
                  ),
                ),
                child: Text(
                  course.code.isEmpty ? 'COURSE' : course.code.toUpperCase(),
                  style: AppTextStyles.micro.copyWith(
                    color: Colors.white,
                    fontSize: 8.5,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
            ),
            Center(
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.9),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 20,
                      offset: const Offset(0, 7),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.play_arrow_rounded,
                  size: 34,
                  color: accent,
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 14,
              child: Row(
                children: [
                  const Icon(
                    Icons.videocam_outlined,
                    size: 14,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'VIDEO PREVIEW',
                    style: AppTextStyles.micro.copyWith(
                      color: Colors.white,
                      fontSize: 8.5,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${course.totalLessons} lessons',
                    style: AppTextStyles.caption.copyWith(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                    ),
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

/// Small decorative circles that keep the fallback hero from feeling flat.
class _HeroCircles extends StatelessWidget {
  const _HeroCircles();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          right: -30,
          top: -42,
          child: Container(
            width: 136,
            height: 136,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
          ),
        ),
        Positioned(
          left: -24,
          bottom: -60,
          child: Container(
            width: 130,
            height: 130,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
          ),
        ),
      ],
    );
  }
}

class _PreviewLessonRow extends StatelessWidget {
  const _PreviewLessonRow({
    required this.lesson,
    required this.locked,
    required this.accent,
  });

  final Lesson lesson;
  final bool locked;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: IconBadge(
        icon: locked ? Icons.lock_outline_rounded : Icons.play_arrow_rounded,
        color: locked ? AppColors.muted : accent,
        tint: locked ? AppColors.neutralSoft : _tint(accent),
        size: 36,
      ),
      title: Text(
        lesson.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.bodyStrong.copyWith(
          fontSize: 13,
          color: locked ? AppColors.ink2 : AppColors.ink,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(
          [
            if (lesson.duration > 0) '${lesson.duration} min',
            if (lesson.videoUrl != null || lesson.videoProvider != null)
              'video lesson',
            if (locked) 'enroll to unlock',
          ].join(' · '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.caption.copyWith(fontSize: 11),
        ),
      ),
      trailing: Icon(
        locked ? Icons.lock_outline_rounded : Icons.chevron_right_rounded,
        size: 17,
        color: locked ? AppColors.muted : accent,
      ),
      dense: true,
    );
  }
}

class _InterestSentCard extends StatelessWidget {
  const _InterestSentCard({required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      color: AppColors.positiveSoft,
      borderColor: const Color(0xFFBFEAD9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBadge(
            icon: Icons.check_circle_outline_rounded,
            color: AppColors.positive,
            tint: Colors.white,
            size: 42,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Interest sent to the admin',
                  style: AppTextStyles.bodyStrong.copyWith(
                    color: AppColors.positive,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'They have been notified and can follow up about enrollment.',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.positive,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CtaButton extends StatelessWidget {
  const _CtaButton({
    required this.label,
    required this.icon,
    required this.color,
    this.onTap,
    this.busy = false,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton.icon(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: enabled
              ? (Color.lerp(color, Colors.black, 0.12) ?? color)
              : AppColors.neutralSoft,
          foregroundColor: enabled ? Colors.white : AppColors.muted,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
        ),
        icon: busy
            ? SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: enabled ? Colors.white : AppColors.muted,
                ),
              )
            : Icon(icon, size: 18),
        label: Text(
          label,
          style: const TextStyle(
            fontFamily: AppFonts.display,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

String? _previewImage(Course course) {
  if (course.thumbnail != null && course.thumbnail!.trim().isNotEmpty) {
    return course.thumbnail;
  }
  final url = course.previewVideoUrl;
  if (url == null || url.trim().isEmpty) return null;
  final uri = Uri.tryParse(url);
  if (uri == null) return null;

  String? id;
  if (uri.host.contains('youtube.com')) {
    id = uri.queryParameters['v'];
    if (id == null) {
      const markers = {'embed', 'shorts', 'live'};
      final index = uri.pathSegments.indexWhere(markers.contains);
      if (index >= 0 && index + 1 < uri.pathSegments.length) {
        id = uri.pathSegments[index + 1];
      }
    }
  } else if (uri.host == 'youtu.be' && uri.pathSegments.isNotEmpty) {
    id = uri.pathSegments.first;
  }
  return id == null ? null : 'https://img.youtube.com/vi/$id/hqdefault.jpg';
}

Color _courseColor(String? hex) {
  final raw = hex?.replaceAll('#', '');
  if (raw == null || raw.isEmpty) return AppColors.accent;
  final value = raw.length == 6 ? 'FF$raw' : raw;
  final parsed = int.tryParse(value, radix: 16);
  return parsed == null ? AppColors.accent : Color(parsed);
}

Color _tint(Color color) => Color.lerp(color, Colors.white, 0.86) ?? AppColors.accentSoft;
