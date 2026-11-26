import 'dotenv/config';
import { PrismaClient } from '@prisma/client';
import bcrypt from 'bcryptjs';

const prisma = new PrismaClient();
const SALT = 12;

/** Idempotent demo dataset: courses, batches, mentor/student links,
 *  attendance, assignments, announcements and messages. Safe to re-run. */
async function main() {
  const hash = (p: string) => bcrypt.hash(p, SALT);

  const admin = await prisma.user.upsert({
    where: { email: 'admin@eduflow.app' },
    update: {},
    create: { email: 'admin@eduflow.app', passwordHash: await hash('Admin@123'), firstName: 'System', lastName: 'Administrator', role: 'ADMIN', status: 'ACTIVE' },
  });
  const mentorUser = await prisma.user.upsert({
    where: { email: 'mentor.john@eduflow.app' },
    update: {},
    create: { email: 'mentor.john@eduflow.app', passwordHash: await hash('Mentor@123'), firstName: 'John', lastName: 'Mentor', role: 'MENTOR', status: 'ACTIVE' },
  });
  const studentUser = await prisma.user.upsert({
    where: { email: 'student.alice@eduflow.app' },
    update: {},
    create: { email: 'student.alice@eduflow.app', passwordHash: await hash('Student@123'), firstName: 'Alice', lastName: 'Student', role: 'STUDENT', status: 'ACTIVE' },
  });

  const mentor = await prisma.mentor.upsert({
    where: { userId: mentorUser.id },
    update: {},
    create: { userId: mentorUser.id, department: 'Computer Science', qualification: 'M.Tech', experience: 8 },
  });
  const student = await prisma.student.upsert({
    where: { userId: studentUser.id },
    update: {},
    create: { userId: studentUser.id, admissionNumber: 'EDF-2026-0100', gender: 'FEMALE' },
  });

  const courseDefs = [
    { title: 'Full Stack Web Development', slug: 'full-stack-web', code: 'FSWD-101', color: '#2196f3', desc: 'HTML, CSS, JavaScript, React and Node.js.' },
    { title: 'Data Science Fundamentals', slug: 'data-science', code: 'DSF-201', color: '#673ab7', desc: 'Python, statistics, visualisation and machine learning.' },
  ];
  const courses: { id: string }[] = [];
  for (const c of courseDefs) {
    const course = await prisma.course.upsert({
      where: { slug: c.slug },
      update: {},
      create: { title: c.title, slug: c.slug, code: c.code, color: c.color, description: c.desc },
    });
    courses.push(course);
    const existingModules = await prisma.module.count({ where: { courseId: course.id } });
    if (existingModules === 0) {
      for (let m = 1; m <= 3; m++) {
        const module = await prisma.module.create({
          data: { courseId: course.id, title: `Module ${m}: ${['Foundations', 'Core Concepts', 'Advanced Topics'][m - 1]}`, order: m },
        });
        for (let l = 1; l <= 4; l++) {
          await prisma.lesson.create({
            data: { moduleId: module.id, title: `Lesson ${l}`, duration: 20 + l * 5, order: l },
          });
        }
      }
    }
  }

  const batchDefs = [
    { name: 'Web Dev — Morning Cohort', code: 'WD-MORN-01', courseId: courses[0].id },
    { name: 'Data Science — Evening Cohort', code: 'DS-EVE-01', courseId: courses[1].id },
  ];
  const batches: { id: string; courseId: string }[] = [];
  for (const b of batchDefs) {
    const batch = await prisma.batch.upsert({
      where: { code: b.code },
      update: {},
      create: { name: b.name, code: b.code, courseId: b.courseId, mentorId: mentor.id, capacity: 30, status: 'ACTIVE', startDate: new Date('2026-01-15'), endDate: new Date('2026-12-15'), classDays: [1, 3, 5], classTime: '10:00' },
    });
    batches.push(batch);
  }

  await prisma.student.update({ where: { id: student.id }, data: { batchId: batches[0].id } });
  const existingEnroll = await prisma.courseEnrollment.findFirst({
    where: { studentId: student.id, courseId: courses[0].id },
  });
  if (!existingEnroll) {
    await prisma.courseEnrollment.create({
      data: { studentId: student.id, courseId: courses[0].id, batchId: batches[0].id },
    });
  }

  const lessons = await prisma.lesson.findMany({ where: { module: { courseId: courses[0].id } }, take: 6 });
  for (const [i, lesson] of lessons.entries()) {
    const existing = await prisma.lessonProgress.findFirst({ where: { lessonId: lesson.id, studentId: student.id } });
    if (!existing) {
      await prisma.lessonProgress.create({
        data: { lessonId: lesson.id, studentId: student.id, mentorId: mentor.id, completed: i < 4, progressPercent: i < 4 ? 100 : i === 4 ? 50 : 0 },
      });
    }
  }

  for (let d = 0; d < 7; d++) {
    const date = new Date();
    date.setHours(0, 0, 0, 0);
    date.setDate(date.getDate() - d);
    const existing = await prisma.attendance.findFirst({ where: { studentId: student.id, date } });
    if (!existing) {
      await prisma.attendance.create({
        data: { batchId: batches[0].id, studentId: student.id, mentorId: mentor.id, date, status: d === 3 ? 'LATE' : d === 5 ? 'ABSENT' : 'PRESENT', markedById: mentorUser.id },
      });
    }
  }

  const assignmentDefs = [
    { title: 'Build a Responsive Landing Page', dueInDays: 5, maxMarks: 100 },
    { title: 'REST API with Authentication', dueInDays: 12, maxMarks: 100 },
    { title: 'Data Exploration Notebook', dueInDays: 8, maxMarks: 50 },
  ];
  for (let i = 0; i < assignmentDefs.length; i++) {
    const a = assignmentDefs[i];
    const dueDate = new Date();
    dueDate.setDate(dueDate.getDate() + a.dueInDays);
    const existing = await prisma.assignment.findFirst({ where: { title: a.title } });
    if (!existing) {
      const assignment = await prisma.assignment.create({
        data: { batchId: batches[i === 2 ? 1 : 0].id, courseId: batches[i === 2 ? 1 : 0].courseId, mentorId: mentor.id, title: a.title, description: 'Submit your work before the deadline.', maxMarks: a.maxMarks, dueDate, status: 'PUBLISHED' },
      });
      if (i === 0) {
        await prisma.assignmentSubmission.create({
          data: { assignmentId: assignment.id, studentId: student.id, content: 'Completed with responsive layout and accessibility.', status: 'GRADED', marks: 88, gradedByMentorId: mentor.id, gradedAt: new Date() },
        });
      }
    }
  }

  const anns = [
    { title: 'Welcome to the new academic term', content: 'Classes begin Monday. Please check your batch schedule.' },
    { title: 'Assignment deadline extended', content: 'The landing page assignment is now due Friday.' },
  ];
  for (const a of anns) {
    const existing = await prisma.announcement.findFirst({ where: { title: a.title } });
    if (!existing) {
      await prisma.announcement.create({ data: { authorId: admin.id, title: a.title, content: a.content, target: 'ALL', publishedAt: new Date(), isActive: true } });
    }
  }

  const notes = [
    { title: 'Welcome to EduFlow', body: 'Your academy dashboard is ready.' },
    { title: 'New assignment posted', body: 'Build a Responsive Landing Page is now available.' },
  ];
  for (const n of notes) {
    const existing = await prisma.notification.findFirst({ where: { recipientId: studentUser.id, title: n.title } });
    if (!existing) await prisma.notification.create({ data: { recipientId: studentUser.id, title: n.title, body: n.body, type: 'SYSTEM' } });
  }

  const msg = await prisma.message.findFirst({ where: { batchId: batches[0].id } });
  if (!msg) {
    await prisma.message.create({ data: { batchId: batches[0].id, senderId: mentorUser.id, content: 'Welcome! Post any questions about the course here.' } });
    await prisma.message.create({ data: { batchId: batches[0].id, senderId: studentUser.id, content: 'Thank you! Looking forward to the classes.' } });
  }

  console.log('Demo seed complete: 2 courses, 2 batches, mentor/student links, attendance, assignments, announcements, messages.');
}

main()
  .catch((e) => { console.error(e); process.exit(1); })
  .finally(async () => { await prisma.$disconnect(); });
