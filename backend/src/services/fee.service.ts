import { prisma } from '../config/prisma';
import { ApiError } from '../utils/ApiError';
import { getPagination } from '../utils/pagination';
import { ACTIVITY_TYPE, PAYMENT_METHODS } from '../constants/enums';
import { createNotification } from './notification.service';
import { logActivity } from './activity.service';

export interface FeeSummary {
  studentId: string;
  admissionNumber: string;
  totalFee: number;
  totalPaid: number;
  remaining: number;
  status: 'PAID' | 'UNPAID' | 'PARTIAL';
  paymentCount: number;
  lastPaymentAt: Date | null;
}

interface FeeRecord {
  totalFee: number;
  feePayments: { amount: number; paidAt: Date }[];
}

const roundMoney = (value: number) => Math.round(value * 100) / 100;

const buildSummary = (
  studentId: string,
  admissionNumber: string,
  record: FeeRecord
): FeeSummary => {
  const payments = record.feePayments ?? [];
  const totalFee = roundMoney(record.totalFee ?? 0);
  const totalPaid = roundMoney(payments.reduce((sum, payment) => sum + payment.amount, 0));
  const remaining = roundMoney(Math.max(totalFee - totalPaid, 0));
  const lastPaymentAt = payments.reduce<Date | null>(
    (latest, payment) => (!latest || payment.paidAt > latest ? payment.paidAt : latest),
    null
  );

  return {
    studentId,
    admissionNumber,
    totalFee,
    totalPaid,
    remaining,
    status:
      remaining === 0 ? 'PAID' : totalPaid === 0 ? 'UNPAID' : 'PARTIAL',
    paymentCount: payments.length,
    lastPaymentAt,
  };
};

const feeSelect = {
  id: true,
  admissionNumber: true,
  totalFee: true,
  userId: true,
  feePayments: { select: { amount: true, paidAt: true } },
} as const;

export const getFeeSummary = async (studentId: string): Promise<FeeSummary> => {
  const student = await prisma.student.findUnique({
    where: { id: studentId },
    select: feeSelect,
  });
  if (!student) throw ApiError.notFound('Student not found.');

  return buildSummary(student.id, student.admissionNumber, student);
};

/** Lightweight balance check used by the lesson-access layer. */
export const isFullyPaid = async (studentId: string): Promise<boolean> => {
  const student = await prisma.student.findUnique({
    where: { id: studentId },
    select: { totalFee: true, feePayments: { select: { amount: true } } },
  });
  if (!student) throw ApiError.notFound('Student not found.');
  const paid = student.feePayments.reduce((sum, payment) => sum + payment.amount, 0);
  return paid >= student.totalFee;
};

export const setStudentTotalFee = async (
  studentId: string,
  totalFee: number,
  actorId?: string,
  ip?: string
) => {
  if (!Number.isFinite(totalFee) || totalFee < 0) {
    throw ApiError.badRequest('Total fee must be zero or greater.');
  }

  const student = await prisma.student.findUnique({
    where: { id: studentId },
    select: feeSelect,
  });
  if (!student) throw ApiError.notFound('Student not found.');

  const updated = await prisma.student.update({
    where: { id: studentId },
    data: { totalFee: roundMoney(totalFee) },
    select: feeSelect,
  });

  await createNotification({
    userId: student.userId,
    title: 'Fee details updated',
    body: `Your total course fee is now ${roundMoney(totalFee)}.`,
    type: 'FEE',
    link: '/student/fees',
  });
  await logActivity({
    userId: actorId,
    type: ACTIVITY_TYPE.SET_FEE,
    action: `Set total fee ${roundMoney(totalFee)} for ${student.admissionNumber}`,
    ip,
  });

  return buildSummary(updated.id, updated.admissionNumber, updated);
};

export const recordStudentPayment = async (
  studentId: string,
  input: {
    amount: number;
    method?: string;
    reference?: string;
    note?: string;
    paidAt?: string;
  },
  actorId?: string,
  ip?: string
) => {
  const student = await prisma.student.findUnique({
    where: { id: studentId },
    select: feeSelect,
  });
  if (!student) throw ApiError.notFound('Student not found.');

  const before = buildSummary(student.id, student.admissionNumber, student);
  const payment = await prisma.feePayment.create({
    data: {
      studentId,
      amount: roundMoney(input.amount),
      method: input.method ?? PAYMENT_METHODS.CASH,
      reference: input.reference || null,
      note: input.note || null,
      paidAt: input.paidAt ? new Date(input.paidAt) : new Date(),
      recordedById: actorId ?? null,
    },
  });

  const after = await getFeeSummary(studentId);
  await createNotification({
    userId: student.userId,
    title: 'Payment recorded',
    body: `${roundMoney(input.amount)} received. Remaining fee: ${after.remaining}.`,
    type: 'FEE',
    link: '/student/fees',
  });
  await logActivity({
    userId: actorId,
    type: ACTIVITY_TYPE.RECORD_PAYMENT,
    action: `Recorded ${payment.method} payment of ${payment.amount} for ${student.admissionNumber}${
      before.remaining === 0 ? ' (already paid in full)' : ''
    }`,
    ip,
  });

  return { payment, fee: after };
};

export const paymentHistory = async (studentId: string, query: Record<string, unknown>) => {
  const { page, limit, skip, sortOrder } = getPagination(query);
  const student = await prisma.student.findUnique({ where: { id: studentId }, select: { id: true } });
  if (!student) throw ApiError.notFound('Student not found.');

  const [total, payments] = await Promise.all([
    prisma.feePayment.count({ where: { studentId } }),
    prisma.feePayment.findMany({
      where: { studentId },
      skip,
      take: limit,
      orderBy: { paidAt: sortOrder },
      include: {
        recordedBy: {
          select: { id: true, firstName: true, lastName: true, role: true },
        },
      },
    }),
  ]);

  return {
    data: payments,
    meta: { page, limit, total, totalPages: Math.ceil(total / limit) || 1 },
  };
};

export const allStudentFees = async (query: Record<string, unknown>) => {
  const { page, limit, skip, sortOrder } = getPagination(query);
  const status = (query.status as string) ?? undefined;
  const search = (query.search as string)?.trim();

  const [total, students] = await Promise.all([
    prisma.student.count(),
    prisma.student.findMany({
      skip,
      take: limit,
      orderBy: { createdAt: sortOrder },
      select: feeSelect,
      where: search
        ? {
            OR: [
              { admissionNumber: { contains: search, mode: 'insensitive' } },
              { user: { firstName: { contains: search, mode: 'insensitive' } } },
              { user: { lastName: { contains: search, mode: 'insensitive' } } },
              { user: { email: { contains: search, mode: 'insensitive' } } },
            ],
          }
        : undefined,
    }),
  ]);

  const summaries = students.map((student) =>
    buildSummary(student.id, student.admissionNumber, student)
  );
  const data = status ? summaries.filter((summary) => summary.status === status) : summaries;

  return { data, meta: { page, limit, total, totalPages: Math.ceil(total / limit) || 1 } };
};

export const feeOverview = async () => {
  const students = await prisma.student.findMany({ select: feeSelect });
  const summaries = students.map((student) =>
    buildSummary(student.id, student.admissionNumber, student)
  );
  return {
    totalFee: roundMoney(summaries.reduce((sum, s) => sum + s.totalFee, 0)),
    totalCollected: roundMoney(summaries.reduce((sum, s) => sum + s.totalPaid, 0)),
    totalOutstanding: roundMoney(summaries.reduce((sum, s) => sum + s.remaining, 0)),
    paidStudents: summaries.filter((s) => s.status === 'PAID').length,
    unpaidStudents: summaries.filter((s) => s.status === 'UNPAID').length,
    partialStudents: summaries.filter((s) => s.status === 'PARTIAL').length,
  };
};
