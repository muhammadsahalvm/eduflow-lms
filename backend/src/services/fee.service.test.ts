import { beforeEach, describe, expect, it, vi } from 'vitest';

const { prismaMock } = vi.hoisted(() => ({
  prismaMock: {
    student: {
      findUnique: vi.fn(),
      update: vi.fn(),
    },
    feePayment: {
      create: vi.fn(),
      count: vi.fn(),
      findMany: vi.fn(),
    },
  },
}));

vi.mock('../config/prisma', () => ({ prisma: prismaMock }));
vi.mock('./notification.service', () => ({ createNotification: vi.fn() }));
vi.mock('./activity.service', () => ({ logActivity: vi.fn() }));

import { getFeeSummary, recordStudentPayment, setStudentTotalFee } from './fee.service';

const student = {
  id: 'student-1',
  admissionNumber: 'EDF-2026-0001',
  userId: 'user-1',
  totalFee: 1000,
  feePayments: [
    { amount: 250, paidAt: new Date('2026-01-01T00:00:00Z') },
    { amount: 250, paidAt: new Date('2026-02-01T00:00:00Z') },
  ],
};

describe('fee.service', () => {
  beforeEach(() => vi.clearAllMocks());

  it('computes paid, remaining and status', async () => {
    prismaMock.student.findUnique.mockResolvedValue(student);
    const summary = await getFeeSummary('student-1');
    expect(summary).toMatchObject({
      totalFee: 1000,
      totalPaid: 500,
      remaining: 500,
      status: 'PARTIAL',
      paymentCount: 2,
    });
  });

  it('never reports a negative balance', async () => {
    prismaMock.student.findUnique.mockResolvedValue({
      ...student,
      feePayments: [{ amount: 1200, paidAt: new Date() }],
    });
    const summary = await getFeeSummary('student-1');
    expect(summary.remaining).toBe(0);
    expect(summary.status).toBe('PAID');
  });

  it('updates the total fee', async () => {
    prismaMock.student.findUnique.mockResolvedValue(student);
    prismaMock.student.update.mockResolvedValue({ ...student, totalFee: 1500 });
    const summary = await setStudentTotalFee('student-1', 1500, 'admin-1');
    expect(summary.totalFee).toBe(1500);
    expect(prismaMock.student.update).toHaveBeenCalledWith({
      where: { id: 'student-1' },
      data: { totalFee: 1500 },
      select: expect.anything(),
    });
  });

  it('records a payment and returns the refreshed balance', async () => {
    prismaMock.student.findUnique
      .mockResolvedValueOnce(student)
      .mockResolvedValueOnce({
        ...student,
        feePayments: [...student.feePayments, { amount: 500, paidAt: new Date() }],
      });
    prismaMock.feePayment.create.mockResolvedValue({
      id: 'payment-1',
      amount: 500,
      method: 'UPI',
    });
    const result = await recordStudentPayment(
      'student-1',
      { amount: 500, method: 'UPI' },
      'admin-1'
    );
    expect(result.fee.remaining).toBe(0);
    expect(result.fee.status).toBe('PAID');
  });
});
