import { Request, Response } from 'express';
import { asyncHandler } from '../utils/asyncHandler';
import { ApiError } from '../utils/ApiError';
import * as studentService from '../services/student.service';
import * as mentorService from '../services/mentor.service';
import * as batchService from '../services/batch.service';
import * as courseService from '../services/course.service';
import * as attendanceService from '../services/attendance.service';
import * as assignmentService from '../services/assignment.service';
import * as announcementService from '../services/announcement.service';
import * as dashboardService from '../services/dashboard.service';
import * as feeService from '../services/fee.service';
import * as accessService from '../services/access.service';
import * as reportService from '../services/report.service';
import * as settingsService from '../services/settings.service';
import { storeUpload } from '../services/upload.service';
import { prisma } from '../config/prisma';
import { USER_STATUS_LABELS } from '../constants/enums';
import { exportCsv, exportExcel, exportPdf } from '../utils/export';

// ---------------- Dashboard ----------------
export const getDashboard = asyncHandler(async (_req: Request, res: Response) => {
  res.json({ success: true, data: await dashboardService.adminDashboard() });
});

// ---------------- Students ----------------
export const listStudents = asyncHandler(async (req: Request, res: Response) => {
  const result = await studentService.studentList(req.query as Record<string, unknown>);
  res.json({ success: true, data: result.data, meta: result.meta });
});

export const getStudent = asyncHandler(async (req: Request, res: Response) => {
  res.json({ success: true, data: await studentService.getStudent(req.params.id) });
});

export const createStudent = asyncHandler(async (req: Request, res: Response) => {
  const student = await studentService.createStudent(req.body);
  res.status(201).json({ success: true, message: 'Student created successfully.', data: student });
});

export const updateStudent = asyncHandler(async (req: Request, res: Response) => {
  const student = await studentService.updateStudent(req.params.id, req.body);
  res.json({ success: true, message: 'Student updated.', data: student });
});

export const deleteStudent = asyncHandler(async (req: Request, res: Response) => {
  res.json({ success: true, data: await studentService.deleteStudent(req.params.id, req) });
});

export const setStudentStatus = asyncHandler(async (req: Request, res: Response) => {
  const result = await studentService.updateStudentStatus(req.params.id, req.body.status);
  res.json({
    success: true,
    message: `Student marked ${(USER_STATUS_LABELS[result.status] ?? result.status).toLowerCase()}.`,
    data: result,
  });
});

export const assignStudentBatch = asyncHandler(async (req: Request, res: Response) => {
  const student = await studentService.assignStudentBatch(req.params.id, req.body.batchId ?? null);
  res.json({ success: true, message: 'Batch updated.', data: student });
});

export const resetStudentPassword = asyncHandler(async (req: Request, res: Response) => {
  const result = await studentService.resetStudentPassword(req.params.id, req.body.password);
  res.json({ success: true, message: result.message, data: result });
});

export const uploadStudentPicture = asyncHandler(async (req: Request, res: Response) => {
  if (!req.file) throw ApiError.badRequest('No image provided.');
  const file = await storeUpload(req.file, 'profile-images');
  await studentService.updateStudentProfileImage(req.params.id, file.url);
  res.json({ success: true, message: 'Profile picture updated.', data: { url: file.url } });
});

// ---------------- Fees & module access ----------------
export const listFees = asyncHandler(async (req: Request, res: Response) => {
  const result = await feeService.allStudentFees(req.query as Record<string, unknown>);
  res.json({ success: true, data: result.data, meta: result.meta });
});

export const feeOverview = asyncHandler(async (_req: Request, res: Response) => {
  res.json({ success: true, data: await feeService.feeOverview() });
});

export const getStudentFee = asyncHandler(async (req: Request, res: Response) => {
  res.json({ success: true, data: await feeService.getFeeSummary(req.params.id) });
});

export const setStudentFee = asyncHandler(async (req: Request, res: Response) => {
  const fee = await feeService.setStudentTotalFee(
    req.params.id,
    req.body.totalFee,
    req.user?.id,
    req.ip
  );
  res.json({ success: true, message: 'Total fee updated.', data: fee });
});

export const recordPayment = asyncHandler(async (req: Request, res: Response) => {
  const result = await feeService.recordStudentPayment(
    req.params.id,
    req.body,
    req.user?.id,
    req.ip
  );
  res.status(201).json({ success: true, message: 'Payment recorded.', data: result });
});

export const listPayments = asyncHandler(async (req: Request, res: Response) => {
  const result = await feeService.paymentHistory(
    req.params.id,
    req.query as Record<string, unknown>
  );
  res.json({ success: true, data: result.data, meta: result.meta });
});

export const listStudentModuleAccess = asyncHandler(async (req: Request, res: Response) => {
  res.json({ success: true, data: await accessService.listStudentModuleAccess(req.params.id) });
});

export const setStudentModuleAccess = asyncHandler(async (req: Request, res: Response) => {
  const override = await accessService.setStudentModuleAccess(
    req.params.id,
    req.params.moduleId,
    req.body.allowed,
    req.body.reason,
    req.user?.id,
    req.ip
  );
  res.json({
    success: true,
    message: override.allowed ? 'Module unlocked for student.' : 'Module locked for student.',
    data: override,
  });
});

export const bulkSetStudentModuleAccess = asyncHandler(async (req: Request, res: Response) => {
  const overrides = await accessService.bulkSetStudentModuleAccess(
    req.params.id,
    req.body.overrides,
    req.user?.id,
    req.ip
  );
  res.json({ success: true, message: 'Module access updated.', data: overrides });
});

export const resetStudentModuleAccess = asyncHandler(async (req: Request, res: Response) => {
  const result = await accessService.removeStudentModuleAccess(
    req.params.id,
    req.params.moduleId,
    req.user?.id,
    req.ip
  );
  res.json({ success: true, message: result.message, data: result });
});

// ---------------- Mentors ----------------
export const listMentors = asyncHandler(async (req: Request, res: Response) => {
  const result = await mentorService.mentorList(req.query as Record<string, unknown>);
  res.json({ success: true, data: result.data, meta: result.meta });
});

export const getMentor = asyncHandler(async (req: Request, res: Response) => {
  res.json({ success: true, data: await mentorService.getMentor(req.params.id) });
});

export const createMentor = asyncHandler(async (req: Request, res: Response) => {
  const mentor = await mentorService.createMentor(req.body);
  res.status(201).json({ success: true, message: 'Mentor created successfully.', data: mentor });
});

export const updateMentor = asyncHandler(async (req: Request, res: Response) => {
  const mentor = await mentorService.updateMentor(req.params.id, req.body);
  res.json({ success: true, message: 'Mentor updated.', data: mentor });
});

export const deleteMentor = asyncHandler(async (req: Request, res: Response) => {
  res.json({ success: true, data: await mentorService.deleteMentor(req.params.id, req) });
});

export const resetMentorPassword = asyncHandler(async (req: Request, res: Response) => {
  const result = await mentorService.resetMentorPassword(req.params.id, req.body.password);
  res.json({ success: true, message: result.message, data: result });
});

export const uploadMentorPicture = asyncHandler(async (req: Request, res: Response) => {
  if (!req.file) throw ApiError.badRequest('No image provided.');
  const file = await storeUpload(req.file, 'profile-images');
  await prisma.user.update({
    where: { id: (await prisma.mentor.findUniqueOrThrow({ where: { id: req.params.id } })).userId },
    data: { profileImage: file.url },
  });
  res.json({ success: true, message: 'Profile picture updated.', data: { url: file.url } });
});

// ---------------- Batches ----------------
export const listBatches = asyncHandler(async (req: Request, res: Response) => {
  const result = await batchService.batchList(req.query as Record<string, unknown>);
  res.json({ success: true, data: result.data, meta: result.meta });
});

export const getBatch = asyncHandler(async (req: Request, res: Response) => {
  res.json({ success: true, data: await batchService.getBatch(req.params.id) });
});

export const createBatch = asyncHandler(async (req: Request, res: Response) => {
  const batch = await batchService.createBatch(req.body);
  res.status(201).json({ success: true, message: 'Batch created.', data: batch });
});

export const updateBatch = asyncHandler(async (req: Request, res: Response) => {
  const batch = await batchService.updateBatch(req.params.id, req.body);
  res.json({ success: true, message: 'Batch updated.', data: batch });
});

export const deleteBatch = asyncHandler(async (req: Request, res: Response) => {
  res.json({
    success: true,
    message: 'Batch deleted.',
    data: await batchService.deleteBatch(req.params.id),
  });
});

export const assignStudents = asyncHandler(async (req: Request, res: Response) => {
  const batch = await batchService.assignStudentsToBatch(req.params.id, req.body.studentIds);
  res.json({ success: true, message: 'Students assigned.', data: batch });
});

export const removeStudent = asyncHandler(async (req: Request, res: Response) => {
  const batch = await batchService.removeStudentFromBatch(req.params.id, req.params.studentId);
  res.json({ success: true, message: 'Student removed from batch.', data: batch });
});

// ---------------- Courses ----------------
export const listCourses = asyncHandler(async (req: Request, res: Response) => {
  const result = await courseService.courseList(req.query as Record<string, unknown>);
  res.json({ success: true, data: result.data, meta: result.meta });
});

export const getCourse = asyncHandler(async (req: Request, res: Response) => {
  res.json({ success: true, data: await courseService.getCourse(req.params.id) });
});

export const createCourse = asyncHandler(async (req: Request, res: Response) => {
  const course = await courseService.createCourse(req.body);
  res.status(201).json({ success: true, message: 'Course created.', data: course });
});

export const updateCourse = asyncHandler(async (req: Request, res: Response) => {
  res.json({
    success: true,
    message: 'Course updated.',
    data: await courseService.updateCourse(req.params.id, req.body),
  });
});

export const deleteCourse = asyncHandler(async (req: Request, res: Response) => {
  res.json({
    success: true,
    message: 'Course deleted.',
    data: await courseService.deleteCourse(req.params.id),
  });
});

export const createModule = asyncHandler(async (req: Request, res: Response) => {
  const module = await courseService.createModule(req.params.courseId, req.body);
  res.status(201).json({ success: true, message: 'Module created.', data: module });
});

export const updateModule = asyncHandler(async (req: Request, res: Response) => {
  res.json({
    success: true,
    message: 'Module updated.',
    data: await courseService.updateModule(req.params.id, req.body),
  });
});

export const deleteModule = asyncHandler(async (req: Request, res: Response) => {
  res.json({
    success: true,
    message: 'Module deleted.',
    data: await courseService.deleteModule(req.params.id),
  });
});

export const createLesson = asyncHandler(async (req: Request, res: Response) => {
  const lesson = await courseService.createLesson(req.params.moduleId, req.body);
  res.status(201).json({ success: true, message: 'Lesson created.', data: lesson });
});

export const updateLesson = asyncHandler(async (req: Request, res: Response) => {
  res.json({
    success: true,
    message: 'Lesson updated.',
    data: await courseService.updateLesson(req.params.id, req.body),
  });
});

export const deleteLesson = asyncHandler(async (req: Request, res: Response) => {
  res.json({
    success: true,
    message: 'Lesson deleted.',
    data: await courseService.deleteLesson(req.params.id),
  });
});

export const uploadLessonFile = asyncHandler(async (req: Request, res: Response) => {
  if (!req.file) throw ApiError.badRequest('No file provided.');
  const isVideo = req.file.mimetype.startsWith('video/');
  const file = await storeUpload(req.file, isVideo ? 'lesson-videos' : 'lesson-files');
  const lesson = isVideo
    ? await courseService.attachLessonVideo(req.params.id, file)
    : await courseService.attachLessonFile(req.params.id, file);
  res.json({
    success: true,
    message: isVideo ? 'Video uploaded.' : 'File attached.',
    data: lesson,
  });
});

// ---------------- Attendance ----------------
export const getAttendance = asyncHandler(async (req: Request, res: Response) => {
  const { batchId, date } = req.query as { batchId?: string; date?: string };
  if (batchId) {
    res.json({
      success: true,
      data: await attendanceService.attendanceForBatchDate(batchId, date),
    });
    return;
  }
  res.json({ success: true, data: await attendanceService.todayAttendanceSummary() });
});

export const markAttendance = asyncHandler(async (req: Request, res: Response) => {
  const result = await attendanceService.markAttendance({
    ...req.body,
    mentorId: req.body.batchId
      ? ((await prisma.batch.findUniqueOrThrow({ where: { id: req.body.batchId } })).mentorId ?? '')
      : '',
    userId: req.user!.id,
    ip: req.ip,
  });
  res.json({ success: true, message: 'Attendance recorded.', data: result });
});

export const getStudentAttendance = asyncHandler(async (req: Request, res: Response) => {
  const { month } = req.query as { month?: string };
  res.json({
    success: true,
    data: await attendanceService.attendanceHistoryForStudent(req.params.id, month),
  });
});

// ---------------- Assignments ----------------
export const listAssignments = asyncHandler(async (req: Request, res: Response) => {
  const result = await assignmentService.assignmentList(req.query as Record<string, unknown>);
  res.json({ success: true, data: result.data, meta: result.meta });
});

export const getAssignment = asyncHandler(async (req: Request, res: Response) => {
  res.json({ success: true, data: await assignmentService.getAssignment(req.params.id) });
});

export const createAssignment = asyncHandler(async (req: Request, res: Response) => {
  const { mentorId } = req.body as { mentorId?: string };
  if (!mentorId) {
    const { ApiError: AE } = await import('../utils/ApiError');
    throw new AE(400, 'mentorId is required.');
  }
  const assignment = await assignmentService.createAssignment(req.body, mentorId);
  res.status(201).json({ success: true, message: 'Assignment created.', data: assignment });
});

export const updateAssignment = asyncHandler(async (req: Request, res: Response) => {
  res.json({
    success: true,
    message: 'Assignment updated.',
    data: await assignmentService.updateAssignment(req.params.id, req.body),
  });
});

export const deleteAssignment = asyncHandler(async (req: Request, res: Response) => {
  res.json({
    success: true,
    message: 'Assignment deleted.',
    data: await assignmentService.deleteAssignment(req.params.id),
  });
});

// ---------------- Announcements ----------------
export const listAnnouncements = asyncHandler(async (req: Request, res: Response) => {
  const result = await announcementService.announcementList(
    req.query as Record<string, unknown>,
    req.user!.role,
    req.user!.id
  );
  res.json({ success: true, data: result.data, meta: result.meta });
});

export const createAnnouncement = asyncHandler(async (req: Request, res: Response) => {
  const announcement = await announcementService.createAnnouncement(req.body, req.user!.id);
  res.status(201).json({ success: true, message: 'Announcement created.', data: announcement });
});

export const updateAnnouncement = asyncHandler(async (req: Request, res: Response) => {
  res.json({
    success: true,
    message: 'Announcement updated.',
    data: await announcementService.updateAnnouncement(req.params.id, req.body),
  });
});

export const deleteAnnouncement = asyncHandler(async (req: Request, res: Response) => {
  res.json({
    success: true,
    message: 'Announcement deleted.',
    data: await announcementService.deleteAnnouncement(req.params.id),
  });
});

// ---------------- Reports ----------------
const reportFilename = (name: string) => `eduflow-${name}-${new Date().toISOString().slice(0, 10)}`;

export const attendanceReport = asyncHandler(async (req: Request, res: Response) => {
  const report = await reportService.attendanceReport(
    req.query as { batchId?: string; from?: string; to?: string }
  );
  const format = (req.query.format as string) ?? 'json';
  if (format === 'csv') return exportCsv(res, reportFilename('attendance'), report.rows);
  if (format === 'xlsx') return exportExcel(res, reportFilename('attendance'), report.rows);
  if (format === 'pdf') {
    return exportPdf(
      res,
      reportFilename('attendance'),
      'Attendance Report',
      report.rows,
      'EduFlow LMS'
    );
  }
  res.json({ success: true, data: report });
});

export const performanceReport = asyncHandler(async (req: Request, res: Response) => {
  const report = await reportService.studentPerformanceReport(
    req.query.batchId as string | undefined
  );
  const format = (req.query.format as string) ?? 'json';
  if (format === 'csv') return exportCsv(res, reportFilename('performance'), report.rows);
  if (format === 'xlsx') return exportExcel(res, reportFilename('performance'), report.rows);
  if (format === 'pdf') {
    return exportPdf(
      res,
      reportFilename('performance'),
      'Student Performance Report',
      report.rows,
      'EduFlow LMS'
    );
  }
  res.json({ success: true, data: report });
});

export const assignmentReport = asyncHandler(async (req: Request, res: Response) => {
  const report = await reportService.assignmentReport(req.query.batchId as string | undefined);
  const format = (req.query.format as string) ?? 'json';
  if (format === 'csv') return exportCsv(res, reportFilename('assignments'), report.rows);
  if (format === 'xlsx') return exportExcel(res, reportFilename('assignments'), report.rows);
  if (format === 'pdf') {
    return exportPdf(
      res,
      reportFilename('assignments'),
      'Assignment Report',
      report.rows,
      'EduFlow LMS'
    );
  }
  res.json({ success: true, data: report });
});

export const batchReport = asyncHandler(async (_req: Request, res: Response) => {
  const report = await reportService.batchReport();
  const format = (_req.query.format as string) ?? 'json';
  if (format === 'csv') return exportCsv(res, reportFilename('batches'), report.rows);
  if (format === 'xlsx') return exportExcel(res, reportFilename('batches'), report.rows);
  if (format === 'pdf') {
    return exportPdf(res, reportFilename('batches'), 'Batch Report', report.rows, 'EduFlow LMS');
  }
  res.json({ success: true, data: report });
});

export const mentorReport = asyncHandler(async (_req: Request, res: Response) => {
  const report = await reportService.mentorReport();
  const format = (_req.query.format as string) ?? 'json';
  if (format === 'csv') return exportCsv(res, reportFilename('mentors'), report.rows);
  if (format === 'xlsx') return exportExcel(res, reportFilename('mentors'), report.rows);
  if (format === 'pdf') {
    return exportPdf(res, reportFilename('mentors'), 'Mentor Report', report.rows, 'EduFlow LMS');
  }
  res.json({ success: true, data: report });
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

export const deleteNotification = asyncHandler(async (req: Request, res: Response) => {
  const notification = await prisma.notification.findFirst({
    where: { id: req.params.id, recipientId: req.user!.id },
  });
  if (!notification) throw ApiError.notFound('Notification not found.');
  await prisma.notification.delete({ where: { id: notification.id } });
  res.json({ success: true, message: 'Notification deleted.' });
});

// ---------------- Settings ----------------
export const getSettings = asyncHandler(async (_req: Request, res: Response) => {
  res.json({ success: true, data: await settingsService.getSettings() });
});

export const updateSettings = asyncHandler(async (req: Request, res: Response) => {
  await settingsService.updateSettings(req.body);
  res.json({
    success: true,
    message: 'Settings saved.',
    data: await settingsService.getSettings(),
  });
});

// ---------------- Activity logs ----------------
export const getActivityLogs = asyncHandler(async (req: Request, res: Response) => {
  const page = Math.max(1, Number(req.query.page) || 1);
  const limit = Math.min(100, Math.max(1, Number(req.query.limit) || 20));
  const [total, logs] = await Promise.all([
    prisma.activityLog.count(),
    prisma.activityLog.findMany({
      skip: (page - 1) * limit,
      take: limit,
      orderBy: { createdAt: 'desc' },
      include: { user: { select: { firstName: true, lastName: true, role: true, email: true } } },
    }),
  ]);
  res.json({
    success: true,
    data: logs,
    meta: { page, limit, total, totalPages: Math.ceil(total / limit) || 1 },
  });
});

// ---------------- Batch Messages ----------------
export const listBatchMessages = asyncHandler(async (req: Request, res: Response) => {
  const batch = await prisma.batch.findUnique({ where: { id: req.params.batchId } });
  if (!batch) throw ApiError.notFound('Batch not found.');

  const messages = await prisma.message.findMany({
    where: { batchId: batch.id },
    orderBy: { createdAt: 'desc' },
    take: 200,
    include: {
      sender: {
        select: { id: true, firstName: true, lastName: true, role: true, profileImage: true },
      },
    },
  });
  res.json({ success: true, data: messages.reverse() });
});

export const sendBatchMessage = asyncHandler(async (req: Request, res: Response) => {
  const batch = await prisma.batch.findUnique({ where: { id: req.params.batchId } });
  if (!batch) throw ApiError.notFound('Batch not found.');
  const content = (req.body.content as string | undefined)?.trim();
  const attachmentUrl = (req.body.attachmentUrl as string | undefined)?.trim() || null;
  if (!content && !attachmentUrl) throw ApiError.badRequest('Message content or attachment is required.');

  const message = await prisma.message.create({
    data: {
      batchId: batch.id,
      senderId: req.user!.id,
      content: content || '',
      attachmentUrl: attachmentUrl || null,
    },
  });
  res.status(201).json({ success: true, data: message });
});

export const uploadChatAttachment = asyncHandler(async (req: Request, res: Response) => {
  if (!req.file) throw ApiError.badRequest('No file provided.');
  const file = await storeUpload(req.file, 'chat-files');
  res.json({ success: true, data: file });
});
