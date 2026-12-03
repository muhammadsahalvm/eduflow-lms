import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';

/// Premium course card used by the student home rail and the course catalogue.
///
/// The banner doubles as a video preview: it uses the course thumbnail when one
/// exists, otherwise it derives a YouTube still from the first lesson video, and
/// finally falls back to a branded gradient so every card still looks finished.
class CourseShowcaseCard extends StatelessWidget {
  const CourseShowcaseCard({
    super.key,
    required this.course,
    required this.onTap,
    this.onInterest,
    this.width,
    this.compact = false,
    this.interestSent = false,
  });

  final Course course;
  final VoidCallback onTap;
  final VoidCallback? onInterest;
  final double? width;
  final bool compact;
  final bool interestSent;

  Color get _accent {
    final raw = course.color?.replaceAll('#', '');
    if (raw == null || raw.isEmpty) return AppColors.accent;
    final value = raw.length == 6 ? 'FF$raw' : raw;
    final parsed = int.tryParse(value, radix: 16);
    return parsed == null ? AppColors.accent : Color(parsed);
  }

  String? get _previewImage {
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

  @override
  Widget build(BuildContext context) {
    final accent = _accent;
    final image = _previewImage;

    return SizedBox(
      width: width,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.xl),
              border: Border.all(color: AppColors.line),
              boxShadow: AppShadows.soft,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _PreviewBanner(
                    course: course,
                    accent: accent,
                    image: image,
                    compact: compact,
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      compact ? 14 : 18,
                      14,
                      compact ? 14 : 18,
                      compact ? 14 : 18,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          course.title,
                          maxLines: compact ? 1 : 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.section.copyWith(
                            fontSize: compact ? 15 : 17,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          course.summary,
                          maxLines: compact ? 2 : 3,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption.copyWith(
                            fontSize: compact ? 11 : 12,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 12,
                          runSpacing: 6,
                          children: [
                            _Meta(
                              icon: Icons.playlist_play_rounded,
                              label: '${course.totalLessons} lessons',
                            ),
                            _Meta(
                              icon: Icons.layers_outlined,
                              label: '${course.moduleCount} modules',
                            ),
                            if (course.enrolledStudents > 0)
                              _Meta(
                                icon: Icons.people_alt_outlined,
                                label: '${course.enrolledStudents} enrolled',
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (course.isEnrolled) ...[
                          Row(
                            children: [
                              Expanded(
                                child: ProgressLine(
                                  course.percent,
                                  color: accent,
                                  height: 6,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${course.percent}%',
                                style: AppTextStyles.bodyStrong.copyWith(
                                  fontSize: 11,
                                  color: accent,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          _CardAction(
                            label: 'Continue learning',
                            icon: Icons.arrow_forward_rounded,
                            color: accent,
                            onTap: onTap,
                          ),
                        ] else
                          _CardAction(
                            label: interestSent ? 'Interest sent' : "I'm interested",
                            icon: interestSent
                                ? Icons.check_circle_outline_rounded
                                : Icons.favorite_border_rounded,
                            color: accent,
                            onTap: interestSent ? null : onInterest,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PreviewBanner extends StatelessWidget {
  const _PreviewBanner({
    required this.course,
    required this.accent,
    required this.image,
    required this.compact,
  });

  final Course course;
  final Color accent;
  final String? image;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final fallback = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent,
            Color.lerp(accent, Colors.black, 0.38) ?? accent,
          ],
        ),
      ),
    );

    return SizedBox(
      height: compact ? 138 : 176,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (image != null)
            Image.network(
              image!,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => fallback,
            )
          else
            fallback,
          Positioned(
            right: -32,
            top: -38,
            child: Container(
              width: 128,
              height: 128,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            left: -20,
            bottom: -50,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.02),
                  Colors.black.withValues(alpha: 0.58),
                ],
                stops: const [0.35, 1],
              ),
            ),
          ),
          Positioned(
            left: 12,
            top: 12,
            child: _GlassPill(
              text: course.code.isEmpty ? 'COURSE' : course.code.toUpperCase(),
            ),
          ),
          if (course.isEnrolled)
            const Positioned(
              right: 12,
              top: 12,
              child: _GlassPill(
                text: 'ENROLLED',
                icon: Icons.verified_rounded,
                tint: AppColors.positive,
              ),
            ),
          Center(
            child: Container(
              width: compact ? 48 : 54,
              height: compact ? 48 : 54,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.88),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Icon(
                Icons.play_arrow_rounded,
                color: accent,
                size: compact ? 28 : 32,
              ),
            ),
          ),
          Positioned(
            left: 14,
            right: 14,
            bottom: 12,
            child: Row(
              children: [
                const Icon(
                  Icons.videocam_outlined,
                  size: 13,
                  color: Colors.white,
                ),
                const SizedBox(width: 5),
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
    );
  }
}

class _GlassPill extends StatelessWidget {
  const _GlassPill({
    required this.text,
    this.icon,
    this.tint = Colors.white,
  });

  final String text;
  final IconData? icon;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.34),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: tint),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: AppTextStyles.micro.copyWith(
              color: Colors.white,
              fontSize: 8.5,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}

class _CardAction extends StatelessWidget {
  const _CardAction({
    required this.label,
    required this.icon,
    required this.color,
    this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final background = enabled
        ? (Color.lerp(color, Colors.black, 0.12) ?? color)
        : AppColors.neutralSoft;
    final foreground = enabled ? Colors.white : AppColors.muted;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: foreground),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontFamily: AppFonts.display,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12.5, color: AppColors.muted),
        const SizedBox(width: 4),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(fontSize: 10.5),
        ),
      ],
    );
  }
}
