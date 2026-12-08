import { Router } from 'express';
import * as student from '../controllers/student.controller';
import { authenticate, authorize } from '../middleware/auth';
import { validate } from '../middleware/validate';
import { upload } from '../middleware/upload';
import { submitAssignmentSchema } from '../validators/index.schema';

const router = Router();

router.use(authenticate, authorize('STUDENT'));

// Dashboard
/**
 * @swagger
 * /student/dashboard:
 *   get:
 *     summary: Get Dashboard
 *     tags: [Student]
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
router.get('/dashboard', student.getDashboard);
router.get('/batch', student.getMyBatch);
/**
 * @swagger
 * /student/me:
 *   get:
 *     summary: Get Me
 *     tags: [Student]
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
router.get('/me', student.getMe);

// ---------------- Courses ----------------
/**
 * @swagger
 * /student/courses:
 *   get:
 *     summary: Get Courses
 *     tags: [Student]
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
router.get('/courses', student.getCourses);
/**
 * @swagger
 * /student/courses/explore:
 *   get:
 *     summary: Get Explore Courses
 *     tags: [Student]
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
router.get('/courses/explore', student.getExploreCourses);
/**
 * @swagger
 * /student/courses/:id/preview:
 *   get:
 *     summary: Get Course Preview
 *     tags: [Student]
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
router.get('/courses/:id/preview', student.getCoursePreview);
/**
 * @swagger
 * /student/courses/:id/interest:
 *   post:
 *     summary: Express Course Interest
 *     tags: [Student]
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
router.post('/courses/:id/interest', student.expressCourseInterest);
/**
 * @swagger
 * /student/courses/:id:
 *   get:
 *     summary: Get Course
 *     tags: [Student]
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
router.get('/courses/:id', student.getCourse);

// ---------------- Fees & module access ----------------
/**
 * @swagger
 * /student/fees:
 *   get:
 *     summary: Get My Fees
 *     tags: [Student]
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
router.get('/fees', student.getMyFees);
/**
 * @swagger
 * /student/fees/payments:
 *   get:
 *     summary: Get My Payments
 *     tags: [Student]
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
router.get('/fees/payments', student.getMyPayments);
/**
 * @swagger
 * /student/modules/access:
 *   get:
 *     summary: Get My Module Access
 *     tags: [Student]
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
router.get('/modules/access', student.getMyModuleAccess);

// ---------------- Attendance ----------------
/**
 * @swagger
 * /student/attendance:
 *   get:
 *     summary: Get Attendance
 *     tags: [Student]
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
router.get('/attendance', student.getAttendance);

// ---------------- Assignments ----------------
/**
 * @swagger
 * /student/assignments:
 *   get:
 *     summary: Get Assignments
 *     tags: [Student]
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
router.get('/assignments', student.getAssignments);
/**
 * @swagger
 * /student/assignments/:id:
 *   get:
 *     summary: Get Assignment
 *     tags: [Student]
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
router.get('/assignments/:id', student.getAssignment);
router.post(
  '/assignments/:id/submit',
  upload.single('file'),
  validate(submitAssignmentSchema),
  student.submitAssignment
);

// ---------------- Announcements ----------------
/**
 * @swagger
 * /student/announcements:
 *   get:
 *     summary: Get Announcements
 *     tags: [Student]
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
router.get('/announcements', student.getAnnouncements);

// ---------------- Notifications ----------------
/**
 * @swagger
 * /student/notifications:
 *   get:
 *     summary: Get Notifications
 *     tags: [Student]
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
router.get('/notifications', student.getNotifications);
/**
 * @swagger
 * /student/notifications/:id/read:
 *   patch:
 *     summary: Mark Notification Read
 *     tags: [Student]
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
router.patch('/notifications/:id/read', student.markNotificationRead);
/**
 * @swagger
 * /student/notifications/read-all:
 *   patch:
 *     summary: Mark All Notifications Read
 *     tags: [Student]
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
router.patch('/notifications/read-all', student.markAllNotificationsRead);

// ---------------- Messaging ----------------
/**
 * @swagger
 * /student/messages:
 *   get:
 *     summary: List Messages
 *     tags: [Student]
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
router.get('/messages', student.listMessages);
router.post('/messages', student.sendMessage);

export default router;
