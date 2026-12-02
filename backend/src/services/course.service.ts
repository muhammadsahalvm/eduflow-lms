import { Prisma } from '@prisma/client';
import { prisma } from '../config/prisma';
import { ApiError } from '../utils/ApiError';
import { getPagination, buildSearchFilter } from '../utils/pagination';
import { normalizeVideoUrl } from '../utils/videoUrl';
import { notifyMany } from './notification.service';
import { logActivity } from './activity.service';
import { ACTIVITY_TYPE } from '../constants/enums';

export const courseList = async (query: Record<string, unknown>) => {
  const { page, limit, skip, sortOrder } = getPagination(query);
  const search = (query.search as string) ?? undefined;

  const orFilter = buildSearchFilter(search, ['title', 'code', 'description']);

  const where: Prisma.CourseWhereInput = orFilter ? { OR: orFilter } : {};

  const [total, courses] = await Promise.all([
    prisma.course.count({ where }),
    prisma.course.findMany({
      where,
      skip,
      take: limit,
      orderBy: { createdAt: sortOrder },
      include: {
        _count: { select: { modules: true, batches: true } },
      },
    }),
  ]);

  return { data: courses, meta: { page, limit, total, totalPages: Math.ceil(total / limit) || 1 } };
};

const previewVideoFor = (lessons: { videoUrl: string | null }[]) => {
  const lessonWithVideo = lessons.find((lesson) => Boolean(lesson.videoUrl));
  return normalizeVideoUrl(lessonWithVideo?.videoUrl);
};

/**
 * The student course catalogue. Unlike the enrolled-courses endpoint, this
 * includes every published course so students can discover and ask about
 * courses they are not enrolled in yet.
 */
export const exploreForStudent = async (studentId: string) => {
  const [courses, enrollments, progress] = await Promise.all([
    prisma.course.findMany({
      orderBy: { createdAt: 'desc' },
      include: {
        modules: {
          orderBy: { order: 'asc' },
          include: {
            lessons: {
              where: { isPublished: true },
              orderBy: { order: 'asc' },
            },
          },
        },
      },
    }),
    prisma.courseEnrollment.findMany({
      where: { studentId },
      select: { courseId: true },
    }),
    prisma.lessonProgress.findMany({
      where: { studentId, completed: true },
      select: { lessonId: true },
    }),
  ]);

  const enrolledCourseIds = new Set(enrollments.map((enrollment) => enrollment.courseId));
  const completedLessonIds = new Set(progress.map((item) => item.lessonId));

  // Counted per course rather than through a relation aggregate: the live
  // catalogue can contain legacy enrollment rows that would break a bulk
  // relation count, and a single bad row must not hide the whole catalogue.
  const enrollmentCounts = await Promise.all(
    courses.map(async (course) => {
      try {
        return await prisma.courseEnrollment.count({ where: { courseId: course.id } });
      } catch {
        return 0;
      }
    })
  );

  return courses.map((course, index) => {
    const lessons = course.modules.flatMap((module) => module.lessons);
    const video = previewVideoFor(lessons);

    return {
      id: course.id,
      title: course.title,
      slug: course.slug,
      code: course.code,
      description: course.description,
      thumbnail: course.thumbnail,
      color: course.color,
      previewVideoUrl: video.url,
      previewVideoProvider: video.provider,
      moduleCount: course.modules.length,
      lessonCount: lessons.length,
      totalLessons: lessons.length,
      completedLessons: lessons.filter((lesson) => completedLessonIds.has(lesson.id))
        .length,
      enrolledStudents: enrollmentCounts[index] ?? 0,
      isEnrolled: enrolledCourseIds.has(course.id),
    };
  });
};

/**
 * Read-only preview of any course. Lesson media is intentionally omitted here;
 * enrolled students use the existing course detail endpoint instead.
 */
export const getCoursePreview = async (studentId: string, courseId: string) => {
  const [course, enrollment] = await Promise.all([
    prisma.course.findUnique({
      where: { id: courseId },
      include: {
        modules: {
          orderBy: { order: 'asc' },
          include: {
            lessons: {
              where: { isPublished: true },
              orderBy: { order: 'asc' },
            },
          },
        },
      },
    }),
    prisma.courseEnrollment.findFirst({ where: { studentId, courseId } }),
  ]);

  if (!course) throw ApiError.notFound('Course not found.');

  const lessons = course.modules.flatMap((module) => module.lessons);
  const video = previewVideoFor(lessons);
  const enrolledStudents = await prisma.courseEnrollment
    .count({ where: { courseId } })
    .catch(() => 0);

  return {
    id: course.id,
    title: course.title,
    slug: course.slug,
    code: course.code,
    description: course.description,
    thumbnail: course.thumbnail,
    color: course.color,
    previewVideoUrl: video.url,
    previewVideoProvider: video.provider,
    moduleCount: course.modules.length,
    lessonCount: lessons.length,
    totalLessons: lessons.length,
    completedLessons: 0,
    enrolledStudents,
    isEnrolled: Boolean(enrollment),
    modules: course.modules.map((module) => ({
      id: module.id,
      title: module.title,
      description: module.description,
      order: module.order,
      lessons: module.lessons.map((lesson) => ({
        id: lesson.id,
        title: lesson.title,
        description: lesson.description,
        duration: lesson.duration,
        order: lesson.order,
        videoProvider: lesson.videoUrl ? lesson.videoProvider : null,
      })),
    })),
  };
};

export const expressCourseInterest = async (studentId: string, courseId: string) => {
  const [student, course, enrollment] = await Promise.all([
    prisma.student.findUnique({
      where: { id: studentId },
      include: {
        user: { select: { firstName: true, lastName: true, email: true } },
      },
    }),
    prisma.course.findUnique({
      where: { id: courseId },
      select: { id: true, title: true, code: true },
    }),
    prisma.courseEnrollment.findFirst({ where: { studentId, courseId } }),
  ]);

  if (!student) throw ApiError.notFound('Student profile not found.');
  if (!course) throw ApiError.notFound('Course not found.');
  if (enrollment) {
    return {
      notified: false,
      message: 'You are already enrolled in this course.',
    };
  }

  const admins = await prisma.user.findMany({
    where: { role: 'ADMIN', status: 'ACTIVE' },
    select: { id: true },
  });
  if (admins.length === 0) {
    throw ApiError.badRequest('No administrator is available to receive this request.');
  }

  const fullName = `${student.user.firstName} ${student.user.lastName}`.trim();
  await notifyMany(
    admins.map((admin) => admin.id),
    {
      title: 'Student interested in a course',
      body: `${fullName || student.user.email} (${student.user.email}) is interested in "${course.title}" (${course.code}).`,
      type: 'SYSTEM',
    }
  );

  await logActivity({
    userId: student.userId,
    type: ACTIVITY_TYPE.UPDATE,
    action: `Expressed interest in ${course.title} (${course.code})`,
  });

  return {
    notified: true,
    message: 'Your interest has been sent to the admin.',
  };
};

export const createCourse = async (input: Record<string, unknown>) => {
  const existing = await prisma.course.findFirst({
    where: {
      OR: [
        { code: input.code as string },
        { slug: (input.title as string).toLowerCase().replace(/[^a-z0-9]+/g, '-') },
      ],
    },
  });
  if (existing) throw ApiError.conflict('A course with this code or title already exists.');

  return prisma.course.create({
    data: {
      title: input.title as string,
      code: input.code as string,
      slug: (input.title as string).toLowerCase().replace(/[^a-z0-9]+/g, '-'),
      description: (input.description as string) ?? undefined,
      color: (input.color as string) ?? '#6366f1',
    },
  });
};

export const getCourse = async (courseId: string) => {
  const course = await prisma.course.findUnique({
    where: { id: courseId },
    include: {
      modules: {
        orderBy: { order: 'asc' },
        include: { lessons: { orderBy: { order: 'asc' } } },
      },
      batches: { select: { id: true, name: true, code: true, status: true } },
    },
  });
  if (!course) throw ApiError.notFound('Course not found.');

  const lessonCount = course.modules.reduce((acc, m) => acc + m.lessons.length, 0);
  const totalDuration = course.modules.reduce(
    (acc, m) => acc + m.lessons.reduce((a, l) => a + l.duration, 0),
    0
  );

  return {
    ...course,
    modules: course.modules.map((module) => ({
      ...module,
      lessons: module.lessons.map((lesson) => {
        const video = normalizeVideoUrl(lesson.videoUrl);
        return { ...lesson, videoUrl: video.url, videoProvider: video.provider };
      }),
    })),
    stats: { modules: course.modules.length, lessons: lessonCount, totalDuration },
  };
};

export const updateCourse = async (courseId: string, input: Record<string, unknown>) => {
  const course = await prisma.course.findUnique({ where: { id: courseId } });
  if (!course) throw ApiError.notFound('Course not found.');

  return prisma.course.update({
    where: { id: courseId },
    data: {
      title: input.title as string | undefined,
      code: input.code as string | undefined,
      description: input.description as string | undefined,
      color: input.color as string | undefined,
      thumbnail: input.thumbnail as string | undefined,
    },
  });
};

export const deleteCourse = async (courseId: string) => {
  const course = await prisma.course.findUnique({ where: { id: courseId } });
  if (!course) throw ApiError.notFound('Course not found.');

  const batches = await prisma.batch.count({ where: { courseId } });
  if (batches > 0) {
    throw ApiError.badRequest('Cannot delete this course because batches are attached to it.');
  }

  return prisma.course.delete({ where: { id: courseId } });
};

export const createModule = async (courseId: string, input: Record<string, unknown>) => {
  const course = await prisma.course.findUnique({ where: { id: courseId } });
  if (!course) throw ApiError.notFound('Course not found.');

  const moduleCount = await prisma.module.count({ where: { courseId } });

  return prisma.module.create({
    data: {
      courseId,
      title: input.title as string,
      description: (input.description as string) ?? undefined,
      order: (input.order as number) ?? moduleCount + 1,
    },
  });
};

export const updateModule = async (moduleId: string, input: Record<string, unknown>) => {
  const module = await prisma.module.findUnique({ where: { id: moduleId } });
  if (!module) throw ApiError.notFound('Module not found.');

  return prisma.module.update({
    where: { id: moduleId },
    data: {
      title: input.title as string | undefined,
      description: input.description as string | undefined,
      order: input.order as number | undefined,
    },
  });
};

export const deleteModule = async (moduleId: string) => {
  const module = await prisma.module.findUnique({ where: { id: moduleId } });
  if (!module) throw ApiError.notFound('Module not found.');
  await prisma.moduleAccessOverride.deleteMany({ where: { moduleId } });
  return prisma.module.delete({ where: { id: moduleId } });
};

export const createLesson = async (moduleId: string, input: Record<string, unknown>) => {
  const module = await prisma.module.findUnique({ where: { id: moduleId } });
  if (!module) throw ApiError.notFound('Module not found.');

  const lessonCount = await prisma.lesson.count({ where: { moduleId } });
  const video = normalizeVideoUrl(input.videoUrl);

  return prisma.lesson.create({
    data: {
      moduleId,
      title: input.title as string,
      description: (input.description as string) ?? undefined,
      videoUrl: video.url ?? undefined,
      videoProvider: video.provider,
      duration: (input.duration as number) ?? 0,
      order: (input.order as number) ?? lessonCount + 1,
      isPublished: (input.isPublished as boolean) ?? true,
    },
  });
};

export const updateLesson = async (lessonId: string, input: Record<string, unknown>) => {
  const lesson = await prisma.lesson.findUnique({ where: { id: lessonId } });
  if (!lesson) throw ApiError.notFound('Lesson not found.');

  const hasVideo = Object.prototype.hasOwnProperty.call(input, 'videoUrl');
  const video = normalizeVideoUrl(input.videoUrl);

  return prisma.lesson.update({
    where: { id: lessonId },
    data: {
      title: input.title as string | undefined,
      description: input.description as string | undefined,
      ...(hasVideo ? { videoUrl: video.url, videoProvider: video.provider } : {}),
      attachmentUrl: input.attachmentUrl as string | undefined,
      attachmentName: input.attachmentName as string | undefined,
      contentType: input.contentType as string | undefined,
      duration: input.duration as number | undefined,
      order: input.order as number | undefined,
      isPublished: input.isPublished as boolean | undefined,
    },
  });
};

export const deleteLesson = async (lessonId: string) => {
  const lesson = await prisma.lesson.findUnique({ where: { id: lessonId } });
  if (!lesson) throw ApiError.notFound('Lesson not found.');
  return prisma.lesson.delete({ where: { id: lessonId } });
};

export const attachLessonFile = async (
  lessonId: string,
  file: { url: string; name: string; contentType: string; size: number }
) => {
  const lesson = await prisma.lesson.findUnique({ where: { id: lessonId } });
  if (!lesson) throw ApiError.notFound('Lesson not found.');

  return prisma.lesson.update({
    where: { id: lessonId },
    data: {
      attachmentUrl: file.url,
      attachmentName: file.name,
      contentType: file.contentType,
    },
  });
};
