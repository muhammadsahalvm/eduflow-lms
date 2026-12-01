import { prisma } from '../config/prisma';
import { ApiError } from '../utils/ApiError';
import { ACTIVITY_TYPE } from '../constants/enums';
import { getFeeSummary } from './fee.service';
import { normalizeVideoUrl } from '../utils/videoUrl';
import { createNotification } from './notification.service';
import { logActivity } from './activity.service';

export type AccessSource = 'GRANT' | 'DENY' | 'PAID' | 'UNPAID';

export interface AccessDecision {
  allowed: boolean;
  source: AccessSource;
  reason: string | null;
}

interface OverrideRow {
  moduleId: string;
  allowed: boolean;
  reason: string | null;
}

/**
 * Resolves the effective access for each module.
 *
 * Rule: full fee payment unlocks every module by default. An explicit admin
 * override for a student wins in either direction — granted modules unlock
 * even with an outstanding balance, denied modules stay locked even when the
 * fees are clear.
 */
export const resolveModuleAccess = async (
  studentId: string,
  moduleIds: string[]
): Promise<Map<string, AccessDecision>> => {
  const uniqueIds = [...new Set(moduleIds)];
  const result = new Map<string, AccessDecision>();
  if (uniqueIds.length === 0) return result;

  const [fee, overrides] = await Promise.all([
    getFeeSummary(studentId),
    prisma.moduleAccessOverride.findMany({
      where: { studentId, moduleId: { in: uniqueIds } },
      select: { moduleId: true, allowed: true, reason: true },
    }),
  ]);

  const overrideMap = new Map<string, OverrideRow>(
    overrides.map((override) => [override.moduleId, override])
  );
  const paidByDefault = fee.status === 'PAID';

  for (const id of uniqueIds) {
    const override = overrideMap.get(id);
    if (override) {
      result.set(id, {
        allowed: override.allowed,
        source: override.allowed ? 'GRANT' : 'DENY',
        reason: override.reason,
      });
    } else {
      result.set(id, {
        allowed: paidByDefault,
        source: paidByDefault ? 'PAID' : 'UNPAID',
        reason: paidByDefault ? null : 'Clear the outstanding fee to unlock this module.',
      });
    }
  }

  return result;
};

export const listStudentModuleAccess = async (studentId: string) => {
  const student = await prisma.student.findUnique({
    where: { id: studentId },
    select: {
      id: true,
      admissionNumber: true,
      userId: true,
      courseEnrollments: {
        select: {
          course: {
            select: {
              id: true,
              title: true,
              modules: {
                orderBy: { order: 'asc' },
                select: {
                  id: true,
                  title: true,
                  order: true,
                  courseId: true,
                },
              },
            },
          },
        },
      },
    },
  });
  if (!student) throw ApiError.notFound('Student not found.');

  const modules = student.courseEnrollments.flatMap((enrollment) =>
    enrollment.course.modules.map((module) => ({
      ...module,
      courseId: enrollment.course.id,
      courseTitle: enrollment.course.title,
    }))
  );
  const decisions = await resolveModuleAccess(
    studentId,
    modules.map((module) => module.id)
  );
  const fee = await getFeeSummary(studentId);

  return {
    studentId,
    fee,
    modules: modules.map((module) => {
      const decision = decisions.get(module.id)!;
      return {
        ...module,
        allowed: decision.allowed,
        source: decision.source,
        reason: decision.reason,
      };
    }),
  };
};

export const setStudentModuleAccess = async (
  studentId: string,
  moduleId: string,
  allowed: boolean,
  reason: string | undefined,
  actorId?: string,
  ip?: string
) => {
  const [student, module] = await Promise.all([
    prisma.student.findUnique({
      where: { id: studentId },
      select: { id: true, admissionNumber: true, userId: true },
    }),
    prisma.module.findUnique({
      where: { id: moduleId },
      select: { id: true, title: true },
    }),
  ]);
  if (!student) throw ApiError.notFound('Student not found.');
  if (!module) throw ApiError.notFound('Module not found.');

  const existing = await prisma.moduleAccessOverride.findFirst({
    where: { studentId, moduleId },
  });
  const data = {
    allowed,
    reason: reason || null,
    updatedAt: new Date(),
  };
  const override = existing
    ? await prisma.moduleAccessOverride.update({ where: { id: existing.id }, data })
    : await prisma.moduleAccessOverride.create({
        data: { studentId, moduleId, ...data },
      });

  await createNotification({
    userId: student.userId,
    title: allowed ? 'Module unlocked' : 'Module locked',
    body: `${module.title} is now ${allowed ? 'available' : 'locked'} for your account.`,
    type: 'SYSTEM',
    link: '/student/courses',
  });
  await logActivity({
    userId: actorId,
    type: allowed ? ACTIVITY_TYPE.GRANT_ACCESS : ACTIVITY_TYPE.REVOKE_ACCESS,
    action: `${allowed ? 'Granted' : 'Revoked'} access to ${module.title} for ${student.admissionNumber}`,
    ip,
  });

  return { ...override, moduleTitle: module.title };
};

export const bulkSetStudentModuleAccess = async (
  studentId: string,
  updates: { moduleId: string; allowed: boolean; reason?: string }[],
  actorId?: string,
  ip?: string
) => {
  const results = [];
  for (const update of updates) {
    results.push(
      await setStudentModuleAccess(
        studentId,
        update.moduleId,
        update.allowed,
        update.reason,
        actorId,
        ip
      )
    );
  }
  return results;
};

export const removeStudentModuleAccess = async (
  studentId: string,
  moduleId: string,
  actorId?: string,
  ip?: string
) => {
  const module = await prisma.module.findUnique({
    where: { id: moduleId },
    select: { title: true },
  });
  if (!module) throw ApiError.notFound('Module not found.');

  await prisma.moduleAccessOverride.deleteMany({ where: { studentId, moduleId } });
  await logActivity({
    userId: actorId,
    type: ACTIVITY_TYPE.UPDATE,
    action: `Reset access rule for ${module.title} (student ${studentId})`,
    ip,
  });
  return { studentId, moduleId, message: 'Module access reset to the fee rule.' };
};

interface LessonLike {
  id: string;
  title: string;
  description: string | null;
  videoUrl: string | null;
  videoProvider?: string | null;
  attachmentUrl: string | null;
  attachmentName: string | null;
  contentType?: string | null;
  duration: number;
  order: number;
  isPublished: boolean;
}

interface ModuleLike<L extends LessonLike> {
  id: string;
  title: string;
  order: number;
  lessons: L[];
}

interface ProgressLike {
  lessonId: string;
  completed: boolean;
  progressPercent: number;
}

const lockedLesson = <L extends LessonLike>(lesson: L) => ({
  id: lesson.id,
  title: lesson.title,
  order: lesson.order,
  duration: lesson.duration,
  isPublished: lesson.isPublished,
  locked: true,
  description: null,
  videoUrl: null,
  videoProvider: null,
  attachmentUrl: null,
  attachmentName: null,
  completed: false,
  progressPercent: 0,
});

const unlockedLesson = <L extends LessonLike>(lesson: L, progress?: ProgressLike) => {
  const normalized = normalizeVideoUrl(lesson.videoUrl);
  return {
    ...lesson,
    videoUrl: normalized.url,
    videoProvider: normalized.provider,
    locked: false,
    completed: progress?.completed ?? false,
    progressPercent: progress?.progressPercent ?? 0,
  };
};

/**
 * Adds `access` metadata to every module and strips lesson content from locked
 * modules. Module titles remain visible to every student.
 */
export const decorateStudentCourses = async <
  T extends { modules: ModuleLike<L>[] },
  L extends LessonLike,
>(
  studentId: string,
  courses: T[],
  progress: ProgressLike[]
) => {
  const moduleIds = courses.flatMap((course) => course.modules.map((module) => module.id));
  const decisions = await resolveModuleAccess(studentId, moduleIds);
  const progressMap = new Map(progress.map((item) => [item.lessonId, item]));

  return courses.map((course) => ({
    ...course,
    modules: course.modules.map((module) => {
      const decision = decisions.get(module.id) ?? {
        allowed: false,
        source: 'UNPAID' as AccessSource,
        reason: 'Access details unavailable.',
      };
      return {
        ...module,
        access: {
          allowed: decision.allowed,
          source: decision.source,
          reason: decision.reason,
        },
        lessons: decision.allowed
          ? module.lessons.map((lesson) => unlockedLesson(lesson, progressMap.get(lesson.id)))
          : module.lessons.map((lesson) => lockedLesson(lesson)),
      };
    }),
  }));
};
