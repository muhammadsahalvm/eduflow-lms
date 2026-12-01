import { beforeEach, describe, expect, it, vi } from 'vitest';

const { prismaMock } = vi.hoisted(() => ({
  prismaMock: {
    student: { findUnique: vi.fn() },
    moduleAccessOverride: { findMany: vi.fn(), findFirst: vi.fn(), create: vi.fn(), update: vi.fn(), deleteMany: vi.fn() },
  },
}));

vi.mock('../config/prisma', () => ({ prisma: prismaMock }));
vi.mock('./notification.service', () => ({ createNotification: vi.fn() }));
vi.mock('./activity.service', () => ({ logActivity: vi.fn() }));

import { decorateStudentCourses, resolveModuleAccess } from './access.service';

const feeRecord = {
  id: 'student-1',
  admissionNumber: 'EDF-2026-0001',
  totalFee: 1000,
  feePayments: [{ amount: 400, paidAt: new Date() }],
};

const lesson = (id: string) => ({
  id,
  title: `Lesson ${id}`,
  description: 'Secret content',
  videoUrl: 'https://drive.google.com/file/d/abc123/view',
  attachmentUrl: 'https://example.com/file.pdf',
  attachmentName: 'notes.pdf',
  duration: 10,
  order: 1,
  isPublished: true,
});

const course = {
  id: 'course-1',
  title: 'Maths',
  modules: [{ id: 'module-1', title: 'Algebra', order: 1, lessons: [lesson('lesson-1')] }],
};

describe('access.service', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    prismaMock.student.findUnique.mockResolvedValue(feeRecord);
    prismaMock.moduleAccessOverride.findMany.mockResolvedValue([]);
  });

  it('locks modules by default when fees are outstanding', async () => {
    const decisions = await resolveModuleAccess('student-1', ['module-1']);
    expect(decisions.get('module-1')).toMatchObject({ allowed: false, source: 'UNPAID' });
  });

  it('lets an explicit grant unlock a module despite an unpaid balance', async () => {
    prismaMock.moduleAccessOverride.findMany.mockResolvedValue([
      { moduleId: 'module-1', allowed: true, reason: 'Scholarship' },
    ]);
    const decisions = await resolveModuleAccess('student-1', ['module-1']);
    expect(decisions.get('module-1')).toMatchObject({ allowed: true, source: 'GRANT' });
  });

  it('lets an explicit denial lock a module even when fees are clear', async () => {
    prismaMock.student.findUnique.mockResolvedValue({ ...feeRecord, feePayments: [{ amount: 1000, paidAt: new Date() }] });
    prismaMock.moduleAccessOverride.findMany.mockResolvedValue([
      { moduleId: 'module-1', allowed: false, reason: 'Content under review' },
    ]);
    const decisions = await resolveModuleAccess('student-1', ['module-1']);
    expect(decisions.get('module-1')).toMatchObject({ allowed: false, source: 'DENY' });
  });

  it('strips content from locked lessons while keeping titles', async () => {
    const [decorated] = await decorateStudentCourses('student-1', [course], []);
    expect(decorated.modules[0].title).toBe('Algebra');
    expect(decorated.modules[0].lessons[0]).toMatchObject({
      title: 'Lesson lesson-1',
      locked: true,
      videoUrl: null,
      attachmentUrl: null,
      description: null,
    });
  });

  it('normalises Drive links for unlocked lessons', async () => {
    prismaMock.student.findUnique.mockResolvedValue({ ...feeRecord, feePayments: [{ amount: 1000, paidAt: new Date() }] });
    const [decorated] = await decorateStudentCourses('student-1', [course], []);
    expect(decorated.modules[0].lessons[0]).toMatchObject({
      locked: false,
      videoUrl: 'https://drive.google.com/file/d/abc123/preview',
      videoProvider: 'GOOGLE_DRIVE',
    });
  });
});
