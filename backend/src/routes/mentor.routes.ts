import { Router } from 'express';
import * as mentor from '../controllers/mentor.controller';
import { authenticate, authorize } from '../middleware/auth';
import { validate } from '../middleware/validate';
import { uploadAny } from '../middleware/upload';
import {
  markAttendanceSchema,
  createAssignmentSchema,
  updateAssignmentSchema,
  createAnnouncementSchema,
  updateAnnouncementSchema,
  gradeSubmissionSchema,
  lessonProgressSchema,
} from '../validators/index.schema';

const router = Router();

router.use(authenticate, authorize('MENTOR'));

// Dashboard
/**
 * @swagger
 * /mentor/dashboard:
 *   get:
 *     summary: Get Dashboard
 *     tags: [Mentor]
 *     security:
 *       - bearerAuth: []
 *     responses:
 *       200:
 *         description: Success
 *       400:
 *         $ref: '#/components/responses/ValidationError'
 *       401:
 *         $ref: '#/components/responses/Unauthorized'
 *       403:
 *         $ref: '#/components/responses/Forbidden'
 */
router.get('/dashboard', mentor.getDashboard);

// ---------------- Batches ----------------
/**
 * @swagger
 * /mentor/batches:
 *   get:
 *     summary: List Batches
 *     tags: [Mentor]
 *     security:
 *       - bearerAuth: []
 *     responses:
 *       200:
 *         description: Success
 *       400:
 *         $ref: '#/components/responses/ValidationError'
 *       401:
 *         $ref: '#/components/responses/Unauthorized'
 *       403:
 *         $ref: '#/components/responses/Forbidden'
 */
router.get('/batches', mentor.listBatches);
/**
 * @swagger
 * /mentor/batches/:id:
 *   get:
 *     summary: Get Batch
 *     tags: [Mentor]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: string
 *     responses:
 *       200:
 *         description: Success
 *       400:
 *         $ref: '#/components/responses/ValidationError'
 *       401:
 *         $ref: '#/components/responses/Unauthorized'
 *       403:
 *         $ref: '#/components/responses/Forbidden'
 */
router.get('/batches/:id', mentor.getBatch);
/**
 * @swagger
 * /mentor/batches/:batchId/students/:studentId/lessons:
 *   get:
 *     summary: List Student Lessons
 *     tags: [Mentor]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: batchId
 *         required: true
 *         schema:
 *           type: string
 *       - in: path
 *         name: studentId
 *         required: true
 *         schema:
 *           type: string
 *     responses:
 *       200:
 *         description: Success
 *       400:
 *         $ref: '#/components/responses/ValidationError'
 *       401:
 *         $ref: '#/components/responses/Unauthorized'
 *       403:
 *         $ref: '#/components/responses/Forbidden'
 */
router.get('/batches/:batchId/students/:studentId/lessons', mentor.listStudentLessons);
router.post(
  '/batches/:batchId/students/:studentId/lessons/:lessonId/progress',
  validate(lessonProgressSchema),
  mentor.updateStudentLessonProgress
);

// ---------------- Reports ----------------
/**
 * @swagger
 * /mentor/reports:
 *   get:
 *     summary: Get Reports
 *     tags: [Mentor]
 *     security:
 *       - bearerAuth: []
 *     responses:
 *       200:
 *         description: Success
 *       400:
 *         $ref: '#/components/responses/ValidationError'
 *       401:
 *         $ref: '#/components/responses/Unauthorized'
 *       403:
 *         $ref: '#/components/responses/Forbidden'
 */
router.get('/reports', mentor.getReports);

// ---------------- Attendance ----------------
/**
 * @swagger
 * /mentor/batches/:batchId/attendance:
 *   get:
 *     summary: Get Attendance
 *     tags: [Mentor]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: batchId
 *         required: true
 *         schema:
 *           type: string
 *     responses:
 *       200:
 *         description: Success
 *       400:
 *         $ref: '#/components/responses/ValidationError'
 *       401:
 *         $ref: '#/components/responses/Unauthorized'
 *       403:
 *         $ref: '#/components/responses/Forbidden'
 */
router.get('/batches/:batchId/attendance', mentor.getAttendance);
router.post('/batches/:batchId/attendance', validate(markAttendanceSchema), mentor.markAttendance);
/**
 * @swagger
 * /mentor/attendance/students/:studentId:
 *   get:
 *     summary: Get Student Attendance
 *     tags: [Mentor]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: studentId
 *         required: true
 *         schema:
 *           type: string
 *     responses:
 *       200:
 *         description: Success
 *       400:
 *         $ref: '#/components/responses/ValidationError'
 *       401:
 *         $ref: '#/components/responses/Unauthorized'
 *       403:
 *         $ref: '#/components/responses/Forbidden'
 */
router.get('/attendance/students/:studentId', mentor.getStudentAttendance);

// ---------------- Assignments ----------------
/**
 * @swagger
 * /mentor/assignments:
 *   get:
 *     summary: List Assignments
 *     tags: [Mentor]
 *     security:
 *       - bearerAuth: []
 *     responses:
 *       200:
 *         description: Success
 *       400:
 *         $ref: '#/components/responses/ValidationError'
 *       401:
 *         $ref: '#/components/responses/Unauthorized'
 *       403:
 *         $ref: '#/components/responses/Forbidden'
 */
router.get('/assignments', mentor.listAssignments);
router.post('/assignments', validate(createAssignmentSchema), mentor.createAssignment);
/**
 * @swagger
 * /mentor/assignments/attachment:
 *   post:
 *     summary: Upload Assignment Attachment
 *     tags: [Mentor]
 *     security:
 *       - bearerAuth: []
 *     requestBody:
 *       required: true
 *       content:
 *         multipart/form-data:
 *           schema:
 *             type: object
 *             properties:
 *               file: { type: string, format: binary }
 *     responses:
 *       200:
 *         description: Success
 *       400:
 *         $ref: '#/components/responses/ValidationError'
 *       401:
 *         $ref: '#/components/responses/Unauthorized'
 *       403:
 *         $ref: '#/components/responses/Forbidden'
 */
router.post('/assignments/attachment', uploadAny.single('file'), mentor.uploadAssignmentAttachment);
router.post('/chat/attachment', uploadAny.single('file'), mentor.uploadChatAttachment);
/**
 * @swagger
 * /mentor/assignments/:id:
 *   get:
 *     summary: Get Assignment
 *     tags: [Mentor]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: string
 *     responses:
 *       200:
 *         description: Success
 *       400:
 *         $ref: '#/components/responses/ValidationError'
 *       401:
 *         $ref: '#/components/responses/Unauthorized'
 *       403:
 *         $ref: '#/components/responses/Forbidden'
 */
router.get('/assignments/:id', mentor.getAssignment);
router.patch('/assignments/:id', validate(updateAssignmentSchema), mentor.updateAssignment);
router.delete('/assignments/:id', mentor.deleteAssignment);
router.post(
  '/assignments/:id/submissions/:submissionId/grade',
  validate(gradeSubmissionSchema),
  mentor.gradeSubmission
);

// ---------------- Notifications ----------------
/**
 * @swagger
 * /mentor/notifications:
 *   get:
 *     summary: Get Notifications
 *     tags: [Mentor]
 *     security:
 *       - bearerAuth: []
 *     responses:
 *       200:
 *         description: Success
 */
router.get('/notifications', mentor.getNotifications);
/**
 * @swagger
 * /mentor/notifications/:id/read:
 *   patch:
 *     summary: Mark Notification Read
 *     tags: [Mentor]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: string
 *     responses:
 *       200:
 *         description: Success
 */
router.patch('/notifications/:id/read', mentor.markNotificationRead);
/**
 * @swagger
 * /mentor/notifications/read-all:
 *   patch:
 *     summary: Mark All Notifications Read
 *     tags: [Mentor]
 *     security:
 *       - bearerAuth: []
 *     responses:
 *       200:
 *         description: Success
 */
router.patch('/notifications/read-all', mentor.markAllNotificationsRead);

// ---------------- Students ----------------
/**
 * @swagger
 * /mentor/students/:id:
 *   get:
 *     summary: Get Student
 *     tags: [Mentor]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: string
 *     responses:
 *       200:
 *         description: Success
 *       400:
 *         $ref: '#/components/responses/ValidationError'
 *       401:
 *         $ref: '#/components/responses/Unauthorized'
 *       403:
 *         $ref: '#/components/responses/Forbidden'
 */
router.get('/students/:id', mentor.getStudent);

// ---------------- Announcements ----------------
/**
 * @swagger
 * /mentor/announcements:
 *   get:
 *     summary: List Announcements
 *     tags: [Mentor]
 *     security:
 *       - bearerAuth: []
 *     responses:
 *       200:
 *         description: Success
 *       400:
 *         $ref: '#/components/responses/ValidationError'
 *       401:
 *         $ref: '#/components/responses/Unauthorized'
 *       403:
 *         $ref: '#/components/responses/Forbidden'
 */
router.get('/announcements', mentor.listAnnouncements);
router.post('/announcements', validate(createAnnouncementSchema), mentor.createAnnouncement);
/**
 * @swagger
 * /mentor/announcements/:id:
 *   patch:
 *     summary: Update Announcement
 *     tags: [Mentor]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: string
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             additionalProperties: true
 *     responses:
 *       200:
 *         description: Success
 *       400:
 *         $ref: '#/components/responses/ValidationError'
 *       401:
 *         $ref: '#/components/responses/Unauthorized'
 *       403:
 *         $ref: '#/components/responses/Forbidden'
 */
router.patch('/announcements/:id', validate(updateAnnouncementSchema), mentor.updateAnnouncement);
router.delete('/announcements/:id', mentor.deleteAnnouncement);

// ---------------- Messaging ----------------
/**
 * @swagger
 * /mentor/batches/:batchId/messages:
 *   get:
 *     summary: List Messages
 *     tags: [Mentor]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: batchId
 *         required: true
 *         schema:
 *           type: string
 *     responses:
 *       200:
 *         description: Success
 *       400:
 *         $ref: '#/components/responses/ValidationError'
 *       401:
 *         $ref: '#/components/responses/Unauthorized'
 *       403:
 *         $ref: '#/components/responses/Forbidden'
 */
router.get('/batches/:batchId/messages', mentor.listMessages);
router.post('/batches/:batchId/messages', mentor.sendMessage);

export default router;
