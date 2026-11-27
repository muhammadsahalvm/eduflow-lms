import type { Prisma } from '@prisma/client';
import { beforeEach, describe, expect, it, vi } from 'vitest';

const { prismaMock } = vi.hoisted(() => ({
  prismaMock: {
    student: { count: vi.fn(), findMany: vi.fn(), findUnique: vi.fn() },
    mentor: { count: vi.fn(), findMany: vi.fn() },
    attendance: { findFirst: vi.fn(), findMany: vi.fn() },
    assignment: { findMany: vi.fn() },
    announcement: { findMany: vi.fn() },
    assignmentSubmission: { findMany: vi.fn() },
    courseEnrollment: { findMany: vi.fn() },
    lesson: { count: vi.fn() },
    lessonProgress: { count: vi.fn() },
  },
}));

vi.mock('../config/prisma', () => ({ prisma: prismaMock }));
vi.mock('./email.service', () => ({ emailTemplates: {}, sendEmail: vi.fn() }));
vi.mock('./notification.service', () => ({ createNotification: vi.fn() }));
vi.mock('./activity.service', () => ({ logActivity: vi.fn() }));

import { studentDashboard } from './dashboard.service';
import { mentorList } from './mentor.service';
import { studentList } from './student.service';

describe('role query shapes', () => {
  beforeEach(() => {
    vi.clearAllMocks();
  });

  it('wraps student search fields in the related user filter', async () => {
    prismaMock.student.count.mockResolvedValue(0);
    prismaMock.student.findMany.mockResolvedValue([]);

    await studentList({ search: 'Bob' });

    const args = prismaMock.student.count.mock.calls[0]?.[0] as {
      where: Prisma.StudentWhereInput;
    };
    expect(args.where.user).toEqual({ status: undefined });
    expect(args.where.OR).toEqual([
      { user: { firstName: { contains: 'Bob', mode: 'insensitive' } } },
      { user: { lastName: { contains: 'Bob', mode: 'insensitive' } } },
      { user: { email: { contains: 'Bob', mode: 'insensitive' } } },
      { admissionNumber: { contains: 'Bob', mode: 'insensitive' } },
    ]);
  });

  it('wraps mentor search fields in the related user filter', async () => {
    prismaMock.mentor.count.mockResolvedValue(0);
    prismaMock.mentor.findMany.mockResolvedValue([]);

    await mentorList({ search: 'John' });

    const args = prismaMock.mentor.count.mock.calls[0]?.[0] as {
      where: Prisma.MentorWhereInput;
    };
    expect(args.where.user).toEqual({ status: undefined });
    expect(args.where.OR).toEqual([
      { user: { firstName: { contains: 'John', mode: 'insensitive' } } },
      { user: { lastName: { contains: 'John', mode: 'insensitive' } } },
      { user: { email: { contains: 'John', mode: 'insensitive' } } },
      { department: { contains: 'John', mode: 'insensitive' } },
    ]);
  });

  it('does not query batch-scoped data for an unassigned student', async () => {
    prismaMock.student.findUnique.mockResolvedValue({
      id: 'student-1',
      batchId: null,
      batch: null,
    });
    prismaMock.attendance.findFirst.mockResolvedValue(null);
    prismaMock.attendance.findMany.mockResolvedValue([]);
    prismaMock.announcement.findMany.mockResolvedValue([]);
    prismaMock.assignmentSubmission.findMany.mockResolvedValue([]);
    prismaMock.courseEnrollment.findMany.mockResolvedValue([]);
    prismaMock.lesson.count.mockResolvedValue(0);
    prismaMock.lessonProgress.count.mockResolvedValue(0);

    const result = await studentDashboard('student-1', 'user-1');

    expect(prismaMock.assignment.findMany).not.toHaveBeenCalled();
    const args = prismaMock.announcement.findMany.mock.calls[0]?.[0] as {
      where: Prisma.AnnouncementWhereInput;
    };
    expect(args.where.OR).toEqual([{ target: 'ALL' }, { target: 'STUDENT', studentId: 'user-1' }]);
    expect(result.stats.courseProgressPercent).toBe(0);
  });
});
