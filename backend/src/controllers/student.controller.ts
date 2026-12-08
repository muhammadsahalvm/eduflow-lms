import { Request, Response } from 'express';
import { asyncHandler } from '../utils/asyncHandler';
import { ApiError } from '../utils/ApiError';
import { prisma } from '../config/prisma';
import * as dashboardService from '../services/dashboard.service';
import * as attendanceService from '../services/attendance.service';
import * as assignmentService from '../services/assignment.service';
import * as announcementService from '../services/announcement.service';
import * as studentService from '../services/student.service';
import * as feeService from '../services/fee.service';
import * as accessService from '../services/access.service';
import * as courseService from '../services/course.service';
import { storeUpload } from '../services/upload.service';

const requireStudentId = (req: Request): string => {
  if (!req.user?.studentId) throw ApiError.forbidden('Student profile not found.');
  return req.user.studentId;
};

export const getDashboard = asyncHandler(async (req: Request, res: Response) => {
  const studentId = requireStudentId(req);
  res.json({
    success: true,
    data: await dashboardService.studentDashboard(studentId, req.user!.id),
  });
});

export const getMe = asyncHandler(async (req: Request, res: Response) => {
  const studentId = requireStudentId(req);
  res.json({ success: true, data: await studentService.getStudent(studentId) });
});

// ---------------- Courses ----------------
export const getCourses = asyncHandler(async (req: Request, res: Response) => {
  const studentId = requireStudentId(req);
  const enrollments = await prisma.courseEnrollment.findMany({
    where: { studentId },
    include: {
      course: {
        include: {
          modules: {
            orderBy: { order: 'asc' },
            include: {
              lessons: { orderBy: { order: 'asc' } },
            },
          },
        },
      },
    },
  });

  const allLessons = enrollments.flatMap((enrollment) =>
    enrollment.course.modules.flatMap((module) => module.lessons)
  );
  const progress = await prisma.lessonProgress.findMany({
    where: { studentId, lessonId: { in: allLessons.map((lesson) => lesson.id) } },
  });
  const decorated = await accessService.decorateStudentCourses(
    studentId,
    enrollments.map((enrollment) => enrollment.course),
    progress
  );

  const courses = decorated.map((course, index) => {
    const lessonIds = new Set(
      enrollments[index].course.modules.flatMap((module) => module.lessons.map((l) => l.id))
    );
    return {
      ...course,
      totalLessons: lessonIds.size,
      completedLessons: progress.filter((item) => item.completed && lessonIds.has(item.lessonId))
        .length,
    };
  });

  res.json({ success: true, data: courses });
});

export const getCourse = asyncHandler(async (req: Request, res: Response) => {
  const studentId = requireStudentId(req);
  const enrollment = await prisma.courseEnrollment.findFirst({
    where: { studentId, courseId: req.params.id },
    include: {
      course: {
        include: {
          modules: {
            orderBy: { order: 'asc' },
            include: { lessons: { orderBy: { order: 'asc' } } },
          },
        },
      },
    },
  });
  if (!enrollment) throw ApiError.forbidden('You are not enrolled in this course.');

  const lessons = enrollment.course.modules.flatMap((module) => module.lessons);
  const progress = await prisma.lessonProgress.findMany({
    where: { studentId, lessonId: { in: lessons.map((lesson) => lesson.id) } },
  });
  const [decorated] = await accessService.decorateStudentCourses(
    studentId,
    [enrollment.course],
    progress
  );

  res.json({
    success: true,
    data: {
      ...decorated,
      isEnrolled: true,
      fee: await feeService.getFeeSummary(studentId),
      totalLessons: lessons.length,
      completedLessons: progress.filter((item) => item.completed).length,
    },
  });
});

export const getExploreCourses = asyncHandler(async (req: Request, res: Response) => {
  const studentId = requireStudentId(req);
  res.json({ success: true, data: await courseService.exploreForStudent(studentId) });
});

export const getCoursePreview = asyncHandler(async (req: Request, res: Response) => {
  const studentId = requireStudentId(req);
  res.json({
    success: true,
    data: await courseService.getCoursePreview(studentId, req.params.id),
  });
});

export const expressCourseInterest = asyncHandler(async (req: Request, res: Response) => {
  const studentId = requireStudentId(req);
  const result = await courseService.expressCourseInterest(studentId, req.params.id);
  res.json({ success: true, message: result.message, data: result });
});

// ---------------- Fees ----------------
export const getMyFees = asyncHandler(async (req: Request, res: Response) => {
  const studentId = requireStudentId(req);
  res.json({ success: true, data: await feeService.getFeeSummary(studentId) });
});

export const getMyPayments = asyncHandler(async (req: Request, res: Response) => {
  const studentId = requireStudentId(req);
  const result = await feeService.paymentHistory(studentId, req.query as Record<string, unknown>);
  res.json({ success: true, data: result.data, meta: result.meta });
});

export const getMyModuleAccess = asyncHandler(async (req: Request, res: Response) => {
  const studentId = requireStudentId(req);
  res.json({ success: true, data: await accessService.listStudentModuleAccess(studentId) });
});

// ---------------- Attendance ----------------
export const getAttendance = asyncHandler(async (req: Request, res: Response) => {
  const studentId = requireStudentId(req);
  const { month } = req.query as { month?: string };
  res.json({
    success: true,
    data: await attendanceService.attendanceHistoryForStudent(studentId, month),
  });
});

// ---------------- Assignments ----------------
export const getAssignments = asyncHandler(async (req: Request, res: Response) => {
  const studentId = requireStudentId(req);
  res.json({ success: true, data: await assignmentService.studentAssignments(studentId) });
});

export const getAssignment = asyncHandler(async (req: Request, res: Response) => {
  const studentId = requireStudentId(req);
  const student = await prisma.student.findUnique({ where: { id: studentId } });
  const assignment = await prisma.assignment.findFirst({
    where: { id: req.params.id, ...(student?.batchId ? { batchId: student.batchId } : {}) },
    include: {
      batch: { select: { name: true, code: true } },
      course: { select: { title: true } },
    },
  });
  if (!assignment) throw ApiError.notFound('Assignment not found.');
  const mySubmission = await prisma.assignmentSubmission.findFirst({
    where: { assignmentId: assignment.id, studentId },
  });
  res.json({ success: true, data: { ...assignment, mySubmission } });
});

export const submitAssignment = asyncHandler(async (req: Request, res: Response) => {
  const studentId = requireStudentId(req);
  const file = req.file ? await storeUpload(req.file, 'submissions') : undefined;
  const submission = await assignmentService.submitAssignment(req.params.id, studentId, {
    content: req.body.content,
    file,
  });
  res.json({ success: true, message: 'Submission saved.', data: submission });
});

// ---------------- Announcements ----------------
export const getAnnouncements = asyncHandler(async (req: Request, res: Response) => {
  const result = await announcementService.announcementList(
    req.query as Record<string, unknown>,
    'STUDENT',
    req.user!.id
  );
  res.json({ success: true, data: result.data, meta: result.meta });
});

// ---------------- Notifications ----------------
export const getNotifications = asyncHandler(async (req: Request, res: Response) => {
  const page = Math.max(1, Number(req.query.page) || 1);
  const limit = Math.min(50, Math.max(1, Number(req.query.limit) || 20));
  const [total, notifications] = await Promise.all([
    prisma.notification.count({ where: { recipientId: req.user!.id } }),
    prisma.notification.findMany({
      where: { recipientId: req.user!.id },
      skip: (page - 1) * limit,
      take: limit,
      orderBy: { createdAt: 'desc' },
    }),
  ]);
  const unread = await prisma.notification.count({
    where: { recipientId: req.user!.id, isRead: false },
  });
  res.json({
    success: true,
    data: notifications,
    meta: { page, limit, total, totalPages: Math.ceil(total / limit) || 1, unread },
  });
});

export const markNotificationRead = asyncHandler(async (req: Request, res: Response) => {
  const notification = await prisma.notification.findFirst({
    where: { id: req.params.id, recipientId: req.user!.id },
  });
  if (!notification) throw ApiError.notFound('Notification not found.');
  const updated = await prisma.notification.update({
    where: { id: notification.id },
    data: { isRead: true },
  });
  res.json({ success: true, data: updated });
});

export const markAllNotificationsRead = asyncHandler(async (req: Request, res: Response) => {
  await prisma.notification.updateMany({
    where: { recipientId: req.user!.id, isRead: false },
    data: { isRead: true },
  });
  res.json({ success: true, message: 'All notifications marked as read.' });
});

// ---------------- Messaging ----------------
export const listMessages = asyncHandler(async (req: Request, res: Response) => {
  const studentId = requireStudentId(req);
  const student = await prisma.student.findUnique({ where: { id: studentId } });
  if (!student?.batchId) throw ApiError.forbidden('No batch assigned.');

  const messages = await prisma.message.findMany({
    where: {
      batchId: student.batchId,
      OR: [{ recipientId: null }, { recipientId: req.user!.id }, { senderId: req.user!.id }],
    },
    orderBy: { createdAt: 'desc' },
    take: 100,
    include: {
      sender: {
        select: { id: true, firstName: true, lastName: true, role: true, profileImage: true },
      },
    },
  });
  res.json({ success: true, data: messages.reverse() });
});

export const sendMessage = asyncHandler(async (req: Request, res: Response) => {
  const studentId = requireStudentId(req);
  const student = await prisma.student.findUnique({ where: { id: studentId } });
  if (!student?.batchId) throw ApiError.forbidden('No batch assigned.');
  const content = (req.body.content as string | undefined)?.trim() || '';
  const attachmentUrl = (req.body.attachmentUrl as string | undefined)?.trim() || null;
  if (!content && !attachmentUrl) throw ApiError.badRequest('Message content or attachment is required.');

  const message = await prisma.message.create({
    data: {
      batchId: student.batchId,
      senderId: req.user!.id,
      content,
      attachmentUrl: attachmentUrl || null,
    },
  });

  const batch = await prisma.batch.findUnique({ where: { id: student.batchId } });
  const mentor = batch?.mentorId
    ? await prisma.mentor.findUnique({ where: { id: batch.mentorId }, select: { userId: true } })
    : null;
  if (mentor) {
    const { createNotification } = await import('../services/notification.service');
    await createNotification({
      userId: mentor.userId,
      title: `New message from student`,
      body: (content || '[Attachment]').slice(0, 120),
      type: 'MESSAGE',
      link: '/mentor/messages',
    });
  }

  res.status(201).json({ success: true, data: message });
});

export const getMyBatch = asyncHandler(async (req: Request, res: Response) => {
  const studentId = requireStudentId(req);
  const student = await prisma.student.findUnique({ where: { id: studentId } });
  if (!student?.batchId) throw ApiError.notFound('No batch assigned.');
  const batch = await prisma.batch.findUnique({
    where: { id: student.batchId },
    include: {
      course: true,
      mentor: { include: { user: { select: { firstName: true, lastName: true, email: true, profileImage: true } } } },
      students: { include: { user: { select: { firstName: true, lastName: true, email: true, profileImage: true, status: true } } } },
    },
  });
  if (!batch) throw ApiError.notFound('Batch not found.');
  res.json({ success: true, data: batch });
});
