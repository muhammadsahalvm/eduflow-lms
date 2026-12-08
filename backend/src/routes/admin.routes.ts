import { Router } from 'express';
import * as admin from '../controllers/admin.controller';
import { authenticate, authorize } from '../middleware/auth';
import { validate } from '../middleware/validate';
import { uploadImage, upload, uploadVideo, uploadAny } from '../middleware/upload';
import {
  createStudentSchema,
  updateStudentSchema,
  studentStatusSchema,
  assignBatchSchema,
  resetPasswordSchema,
  createMentorSchema,
  updateMentorSchema,
  createBatchSchema,
  updateBatchSchema,
  batchStudentsSchema,
  createCourseSchema,
  updateCourseSchema,
  createModuleSchema,
  updateModuleSchema,
  createLessonSchema,
  updateLessonSchema,
  markAttendanceSchema,
  createAssignmentSchema,
  updateAssignmentSchema,
  createAnnouncementSchema,
  updateAnnouncementSchema,
  setTotalFeeSchema,
  recordPaymentSchema,
  moduleAccessSchema,
  bulkModuleAccessSchema,
} from '../validators/index.schema';

const router = Router();

router.use(authenticate, authorize('ADMIN'));

// Dashboard
/**
 * @swagger
 * /admin/dashboard:
 *   get:
 *     summary: Admin dashboard statistics and charts
 *     tags: [Admin]
 *     security: [{ bearerAuth: [] }]
 *     responses:
 *       200: { description: Dashboard data }
 */
router.get('/dashboard', admin.getDashboard);

// ---------------- Students ----------------
/**
 * @swagger
 * /admin/students:
 *   get:
 *     summary: List Students
 *     tags: [Admin]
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
router.get('/students', admin.listStudents);
router.post('/students', validate(createStudentSchema), admin.createStudent);
/**
 * @swagger
 * /admin/students/:id:
 *   get:
 *     summary: Get Student
 *     tags: [Admin]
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
router.get('/students/:id', admin.getStudent);
router.patch('/students/:id', validate(updateStudentSchema), admin.updateStudent);
router.delete('/students/:id', admin.deleteStudent);
/**
 * @swagger
 * /admin/students/:id/status:
 *   patch:
 *     summary: Set Student Status
 *     tags: [Admin]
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
router.patch('/students/:id/status', validate(studentStatusSchema), admin.setStudentStatus);
/**
 * @swagger
 * /admin/students/:id/batch:
 *   patch:
 *     summary: Assign Student Batch
 *     tags: [Admin]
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
router.patch('/students/:id/batch', validate(assignBatchSchema), admin.assignStudentBatch);
router.post(
  '/students/:id/reset-password',
  validate(resetPasswordSchema),
  admin.resetStudentPassword
);
router.post(
  '/students/:id/profile-picture',
  uploadImage.single('image'),
  admin.uploadStudentPicture
);

// ---------------- Fees & module access ----------------
/**
 * @swagger
 * /admin/fees/overview:
 *   get:
 *     summary: Fee Overview
 *     tags: [Admin]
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
router.get('/fees/overview', admin.feeOverview);
/**
 * @swagger
 * /admin/fees:
 *   get:
 *     summary: List Fees
 *     tags: [Admin]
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
router.get('/fees', admin.listFees);
/**
 * @swagger
 * /admin/students/:id/fee:
 *   get:
 *     summary: Get Student Fee
 *     tags: [Admin]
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
router.get('/students/:id/fee', admin.getStudentFee);
router.put('/students/:id/fee', validate(setTotalFeeSchema), admin.setStudentFee);
/**
 * @swagger
 * /admin/students/:id/payments:
 *   post:
 *     summary: Record Payment
 *     tags: [Admin]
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
router.post('/students/:id/payments', validate(recordPaymentSchema), admin.recordPayment);
router.get('/students/:id/payments', admin.listPayments);
/**
 * @swagger
 * /admin/students/:id/modules/access:
 *   get:
 *     summary: List Student Module Access
 *     tags: [Admin]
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
router.get('/students/:id/modules/access', admin.listStudentModuleAccess);
router.put('/students/:id/modules/access', validate(bulkModuleAccessSchema), admin.bulkSetStudentModuleAccess);
router.put(
  '/students/:id/modules/:moduleId/access',
  validate(moduleAccessSchema),
  admin.setStudentModuleAccess
);
/**
 * @swagger
 * /admin/students/:id/modules/:moduleId/access:
 *   delete:
 *     summary: Reset Student Module Access
 *     tags: [Admin]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: string
 *       - in: path
 *         name: moduleId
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
router.delete('/students/:id/modules/:moduleId/access', admin.resetStudentModuleAccess);

// ---------------- Mentors ----------------
/**
 * @swagger
 * /admin/mentors:
 *   get:
 *     summary: List Mentors
 *     tags: [Admin]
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
router.get('/mentors', admin.listMentors);
router.post('/mentors', validate(createMentorSchema), admin.createMentor);
/**
 * @swagger
 * /admin/mentors/:id:
 *   get:
 *     summary: Get Mentor
 *     tags: [Admin]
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
router.get('/mentors/:id', admin.getMentor);
router.patch('/mentors/:id', validate(updateMentorSchema), admin.updateMentor);
router.delete('/mentors/:id', admin.deleteMentor);
router.post(
  '/mentors/:id/reset-password',
  validate(resetPasswordSchema),
  admin.resetMentorPassword
);
/**
 * @swagger
 * /admin/mentors/:id/profile-picture:
 *   post:
 *     summary: Upload Mentor Picture
 *     tags: [Admin]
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
 *         multipart/form-data:
 *           schema:
 *             type: object
 *             properties:
 *               image: { type: string, format: binary }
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
router.post('/mentors/:id/profile-picture', uploadImage.single('image'), admin.uploadMentorPicture);

// ---------------- Batches ----------------
/**
 * @swagger
 * /admin/batches:
 *   get:
 *     summary: List Batches
 *     tags: [Admin]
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
router.get('/batches', admin.listBatches);
router.post('/batches', validate(createBatchSchema), admin.createBatch);
/**
 * @swagger
 * /admin/batches/:id:
 *   get:
 *     summary: Get Batch
 *     tags: [Admin]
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
router.get('/batches/:id', admin.getBatch);
router.patch('/batches/:id', validate(updateBatchSchema), admin.updateBatch);
router.delete('/batches/:id', admin.deleteBatch);
/**
 * @swagger
 * /admin/batches/:id/students:
 *   post:
 *     summary: Assign Students
 *     tags: [Admin]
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
router.post('/batches/:id/students', validate(batchStudentsSchema), admin.assignStudents);
/**
 * @swagger
 * /admin/batches/:id/students/:studentId:
 *   delete:
 *     summary: Remove Student
 *     tags: [Admin]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: id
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
router.delete('/batches/:id/students/:studentId', admin.removeStudent);

router.get('/batches/:batchId/messages', admin.listBatchMessages);
router.post('/batches/:batchId/messages', admin.sendBatchMessage);

// ---------------- Courses ----------------
/**
 * @swagger
 * /admin/courses:
 *   get:
 *     summary: List Courses
 *     tags: [Admin]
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
router.get('/courses', admin.listCourses);
router.post('/courses', validate(createCourseSchema), admin.createCourse);
/**
 * @swagger
 * /admin/courses/:id:
 *   get:
 *     summary: Get Course
 *     tags: [Admin]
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
router.get('/courses/:id', admin.getCourse);
router.patch('/courses/:id', validate(updateCourseSchema), admin.updateCourse);
router.delete('/courses/:id', admin.deleteCourse);
/**
 * @swagger
 * /admin/courses/:courseId/modules:
 *   post:
 *     summary: Create Module
 *     tags: [Admin]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: courseId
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
router.post('/courses/:courseId/modules', validate(createModuleSchema), admin.createModule);
/**
 * @swagger
 * /admin/modules/:id:
 *   patch:
 *     summary: Update Module
 *     tags: [Admin]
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
router.patch('/modules/:id', validate(updateModuleSchema), admin.updateModule);
router.delete('/modules/:id', admin.deleteModule);
/**
 * @swagger
 * /admin/modules/:moduleId/lessons:
 *   post:
 *     summary: Create Lesson
 *     tags: [Admin]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: moduleId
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
router.post('/modules/:moduleId/lessons', validate(createLessonSchema), admin.createLesson);
/**
 * @swagger
 * /admin/lessons/:id:
 *   patch:
 *     summary: Update Lesson
 *     tags: [Admin]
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
router.patch('/lessons/:id', validate(updateLessonSchema), admin.updateLesson);
router.delete('/lessons/:id', admin.deleteLesson);
/**
 * @swagger
 * /admin/lessons/:id/file:
 *   post:
 *     summary: Upload Lesson File
 *     tags: [Admin]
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
router.post('/lessons/:id/file', upload.single('file'), admin.uploadLessonFile);
/**
 * @swagger
 * /admin/lessons/:id/video:
 *   post:
 *     summary: Upload Lesson File
 *     tags: [Admin]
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
 *         multipart/form-data:
 *           schema:
 *             type: object
 *             properties:
 *               video: { type: string, format: binary }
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
router.post('/lessons/:id/video', uploadVideo.single('video'), admin.uploadLessonFile);

router.post('/chat/attachment', uploadAny.single('file'), admin.uploadChatAttachment);

// ---------------- Attendance ----------------
/**
 * @swagger
 * /admin/attendance:
 *   get:
 *     summary: Get Attendance
 *     tags: [Admin]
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
router.get('/attendance', admin.getAttendance);
router.post('/attendance', validate(markAttendanceSchema), admin.markAttendance);
/**
 * @swagger
 * /admin/attendance/students/:id:
 *   get:
 *     summary: Get Student Attendance
 *     tags: [Admin]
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
router.get('/attendance/students/:id', admin.getStudentAttendance);

// ---------------- Assignments ----------------
/**
 * @swagger
 * /admin/assignments:
 *   get:
 *     summary: List Assignments
 *     tags: [Admin]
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
router.get('/assignments', admin.listAssignments);
router.post('/assignments', validate(createAssignmentSchema), admin.createAssignment);
/**
 * @swagger
 * /admin/assignments/:id:
 *   get:
 *     summary: Get Assignment
 *     tags: [Admin]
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
router.get('/assignments/:id', admin.getAssignment);
router.patch('/assignments/:id', validate(updateAssignmentSchema), admin.updateAssignment);
router.delete('/assignments/:id', admin.deleteAssignment);

// ---------------- Announcements ----------------
/**
 * @swagger
 * /admin/announcements:
 *   get:
 *     summary: List Announcements
 *     tags: [Admin]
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
router.get('/announcements', admin.listAnnouncements);
router.post('/announcements', validate(createAnnouncementSchema), admin.createAnnouncement);
/**
 * @swagger
 * /admin/announcements/:id:
 *   patch:
 *     summary: Update Announcement
 *     tags: [Admin]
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
router.patch('/announcements/:id', validate(updateAnnouncementSchema), admin.updateAnnouncement);
router.delete('/announcements/:id', admin.deleteAnnouncement);

// ---------------- Reports ----------------
/**
 * @swagger
 * /admin/reports/attendance:
 *   get:
 *     summary: Attendance Report
 *     tags: [Admin]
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
router.get('/reports/attendance', admin.attendanceReport);
/**
 * @swagger
 * /admin/reports/performance:
 *   get:
 *     summary: Performance Report
 *     tags: [Admin]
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
router.get('/reports/performance', admin.performanceReport);
/**
 * @swagger
 * /admin/reports/assignments:
 *   get:
 *     summary: Assignment Report
 *     tags: [Admin]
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
router.get('/reports/assignments', admin.assignmentReport);
/**
 * @swagger
 * /admin/reports/batches:
 *   get:
 *     summary: Batch Report
 *     tags: [Admin]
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
router.get('/reports/batches', admin.batchReport);
/**
 * @swagger
 * /admin/reports/mentors:
 *   get:
 *     summary: Mentor Report
 *     tags: [Admin]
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
router.get('/reports/mentors', admin.mentorReport);

// ---------------- Notifications ----------------
/**
 * @swagger
 * /admin/notifications:
 *   get:
 *     summary: Get Notifications
 *     tags: [Admin]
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
router.get('/notifications', admin.getNotifications);
/**
 * @swagger
 * /admin/notifications/:id/read:
 *   patch:
 *     summary: Mark Notification Read
 *     tags: [Admin]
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
router.patch('/notifications/:id/read', admin.markNotificationRead);
/**
 * @swagger
 * /admin/notifications/read-all:
 *   patch:
 *     summary: Mark All Notifications Read
 *     tags: [Admin]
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
router.patch('/notifications/read-all', admin.markAllNotificationsRead);
/**
 * @swagger
 * /admin/notifications/:id:
 *   delete:
 *     summary: Delete Notification
 *     tags: [Admin]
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
router.delete('/notifications/:id', admin.deleteNotification);

// ---------------- Settings ----------------
/**
 * @swagger
 * /admin/settings:
 *   get:
 *     summary: Get Settings
 *     tags: [Admin]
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
router.get('/settings', admin.getSettings);
router.put('/settings', admin.updateSettings);

// ---------------- Activity logs ----------------
/**
 * @swagger
 * /admin/activity-logs:
 *   get:
 *     summary: Get Activity Logs
 *     tags: [Admin]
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
router.get('/activity-logs', admin.getActivityLogs);

export default router;
