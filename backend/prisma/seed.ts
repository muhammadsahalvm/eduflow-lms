import 'dotenv/config';
import { PrismaClient } from '@prisma/client';
import bcrypt from 'bcryptjs';
import { CAREER_MILESTONES } from '../src/constants/enums';

const prisma = new PrismaClient();

const SALT_ROUNDS = 12;

/**
 * Creates the initial admin account, matching demo role accounts (each with
 * its Mentor/Student profile), one teaching record shared by those roles,
 * and default settings. The teaching record is idempotent and gives the
 * student, mentor and admin views real API data on first run.
 *
 * Set ADMIN_EMAIL / ADMIN_PASSWORD env vars before running in production.
 */
async function main() {
  const email = process.env.ADMIN_EMAIL ?? 'admin@eduflow.app';
  const password = process.env.ADMIN_PASSWORD ?? 'Admin@123';

  if (process.env.NODE_ENV === 'production' && !process.env.ADMIN_PASSWORD) {
    throw new Error('ADMIN_PASSWORD env var is required to seed in production.');
  }

  console.log('Seeding EduFlow LMS database (admin, demo roles + settings)...');

  await prisma.user.upsert({
    where: { email },
    update: {},
    create: {
      email,
      passwordHash: await bcrypt.hash(password, SALT_ROUNDS),
      firstName: 'System',
      lastName: 'Administrator',
      role: 'ADMIN',
      status: 'ACTIVE',
    },
  });
  console.log('Admin:', email);

  // Demo role accounts matching README.md, so all three dashboards can be shown.
  const demoUsers = [
    { email: 'mentor.john@eduflow.app', password: 'Mentor@123', firstName: 'John', lastName: 'Mentor', role: 'MENTOR' },
    { email: 'student.alice@eduflow.app', password: 'Student@123', firstName: 'Alice', lastName: 'Student', role: 'STUDENT' },
  ];
  for (const demo of demoUsers) {
    const user = await prisma.user.upsert({
      where: { email: demo.email },
      update: {},
      create: {
        email: demo.email,
        passwordHash: await bcrypt.hash(demo.password, SALT_ROUNDS),
        firstName: demo.firstName,
        lastName: demo.lastName,
        role: demo.role,
        status: 'ACTIVE',
      },
    });
    // The role guard on /api/mentor and /api/student resolves the profile id
    // from the token. Create it so the seeded demo accounts work immediately.
    if (demo.role === 'MENTOR') {
      await prisma.mentor.upsert({
        where: { userId: user.id },
        update: {},
        create: { userId: user.id, department: 'Computer Science' },
      });
    } else {
      await prisma.student.upsert({
        where: { userId: user.id },
        update: {},
        create: { userId: user.id, admissionNumber: 'EDF-DEMO-0001' },
      });
    }
    console.log('Demo user:', demo.email);
  }

  // One teaching record shared by the three demo roles. It is created with
  // the same models the app uses, so every role opens on real API data.
  const adminUser = await prisma.user.findUniqueOrThrow({ where: { email } });
  const mentorUser = await prisma.user.findUniqueOrThrow({
    where: { email: 'mentor.john@eduflow.app' },
  });
  const studentUser = await prisma.user.findUniqueOrThrow({
    where: { email: 'student.alice@eduflow.app' },
  });
  const mentorProfile = await prisma.mentor.findUniqueOrThrow({
    where: { userId: mentorUser.id },
  });
  const studentProfile = await prisma.student.findUniqueOrThrow({
    where: { userId: studentUser.id },
  });

  const course = await prisma.course.upsert({
    where: { slug: 'eduflow-foundations' },
    update: { title: 'Learning Foundations', color: '#2F5F9E' },
    create: {
      title: 'Learning Foundations',
      slug: 'eduflow-foundations',
      code: 'EDF-101',
      description: 'The shared orientation course for the demo cohort.',
      color: '#2F5F9E',
    },
  });

  let courseModule = await prisma.module.findFirst({
    where: { courseId: course.id, title: 'Orientation' },
  });
  if (!courseModule) {
    courseModule = await prisma.module.create({
      data: { courseId: course.id, title: 'Orientation', order: 1 },
    });
  }

  // Every course ends with the same four career stages, in this order.
  for (const [index, milestone] of CAREER_MILESTONES.entries()) {
    const existing = await prisma.module.findFirst({
      where: { courseId: course.id, kind: milestone.kind },
    });
    if (!existing) {
      await prisma.module.create({
        data: {
          courseId: course.id,
          title: milestone.title,
          description: milestone.description,
          kind: milestone.kind,
          order: 1000 + index,
        },
      });
    }
  }

  const lessonTitles = [
    'How the workspace works',
    'Reading your progress',
    'Submitting an assignment',
  ];
  const lessons: { id: string }[] = [];
  for (const [index, title] of lessonTitles.entries()) {
    let lesson = await prisma.lesson.findFirst({
      where: { moduleId: courseModule.id, title },
    });
    if (!lesson) {
      lesson = await prisma.lesson.create({
        data: {
          moduleId: courseModule.id,
          title,
          order: index + 1,
          duration: 10 + index * 5,
          isPublished: true,
        },
      });
    }
    lessons.push(lesson);
  }

  for (const lesson of lessons.slice(0, 2)) {
    const progress = await prisma.lessonProgress.findFirst({
      where: { studentId: studentProfile.id, lessonId: lesson.id },
    });
    if (!progress) {
      await prisma.lessonProgress.create({
        data: {
          studentId: studentProfile.id,
          lessonId: lesson.id,
          mentorId: mentorProfile.id,
          completed: true,
          completedAt: new Date(),
          progressPercent: 100,
        },
      });
    } else if (!progress.completed) {
      await prisma.lessonProgress.update({
        where: { id: progress.id },
        data: { completed: true, completedAt: new Date(), progressPercent: 100 },
      });
    }
  }

  const demoStart = new Date();
  const classDays = [demoStart.getDay(), (demoStart.getDay() + 2) % 7].sort(
    (a, b) => a - b
  );
  const endDate = new Date(Date.now() + 180 * 24 * 60 * 60 * 1000);

  const batch = await prisma.batch.upsert({
    where: { code: 'EDF-DEMO-A' },
    update: {
      name: 'Demo Morning Cohort',
      courseId: course.id,
      mentorId: mentorProfile.id,
      status: 'ACTIVE',
      startDate: demoStart,
      endDate,
      classDays,
      classTime: '10:00',
      capacity: 30,
    },
    create: {
      name: 'Demo Morning Cohort',
      code: 'EDF-DEMO-A',
      courseId: course.id,
      mentorId: mentorProfile.id,
      status: 'ACTIVE',
      startDate: demoStart,
      endDate,
      classDays,
      classTime: '10:00',
      capacity: 30,
      description: 'A live cohort shared by the demo mentor and student.',
    },
  });

  const enrollment = await prisma.courseEnrollment.findFirst({
    where: { studentId: studentProfile.id, courseId: course.id },
  });
  if (!enrollment) {
    await prisma.courseEnrollment.create({
      data: { studentId: studentProfile.id, courseId: course.id, batchId: batch.id },
    });
  } else if (enrollment.batchId !== batch.id) {
    await prisma.courseEnrollment.update({
      where: { id: enrollment.id },
      data: { batchId: batch.id },
    });
  }

  await prisma.student.update({
    where: { id: studentProfile.id },
    data: { batchId: batch.id },
  });

  const assignmentTitle = 'Orientation review';
  const dueDate = new Date(Date.now() + 3 * 24 * 60 * 60 * 1000);
  let assignment = await prisma.assignment.findFirst({
    where: { batchId: batch.id, title: assignmentTitle },
  });
  if (!assignment) {
    assignment = await prisma.assignment.create({
      data: {
        batchId: batch.id,
        courseId: course.id,
        mentorId: mentorProfile.id,
        title: assignmentTitle,
        description: 'Summarise the first two lessons.',
        instructions: 'Write a short review and submit it here.',
        maxMarks: 20,
        dueDate,
        status: 'PUBLISHED',
      },
    });
  } else {
    await prisma.assignment.update({
      where: { id: assignment.id },
      data: { dueDate, status: 'PUBLISHED', courseId: course.id, mentorId: mentorProfile.id },
    });
  }

  const submission = await prisma.assignmentSubmission.findFirst({
    where: { assignmentId: assignment.id, studentId: studentProfile.id },
  });
  if (!submission) {
    await prisma.assignmentSubmission.create({
      data: {
        assignmentId: assignment.id,
        studentId: studentProfile.id,
        content: 'Orientation review submitted from the demo record.',
        status: 'GRADED',
        marks: 18,
        gradedAt: new Date(),
        gradedByMentorId: mentorProfile.id,
      },
    });
  } else if (submission.marks === null) {
    await prisma.assignmentSubmission.update({
      where: { id: submission.id },
      data: { marks: 18, gradedAt: new Date(), gradedByMentorId: mentorProfile.id },
    });
  }

  const today = new Date();
  today.setUTCHours(0, 0, 0, 0);
  const attendance = await prisma.attendance.findFirst({
    where: { studentId: studentProfile.id, date: today },
  });
  if (!attendance) {
    await prisma.attendance.create({
      data: {
        batchId: batch.id,
        studentId: studentProfile.id,
        mentorId: mentorProfile.id,
        date: today,
        status: 'PRESENT',
        markedById: adminUser.id,
      },
    });
  } else if (attendance.status !== 'PRESENT') {
    await prisma.attendance.update({
      where: { id: attendance.id },
      data: { status: 'PRESENT' },
    });
  }
  console.log('Demo teaching record: Learning Foundations, Demo Morning Cohort');

  await prisma.settings.upsert({
    where: { id: 'default' },
    update: {},
    create: {
      id: 'default',
      data: {
        instituteName: 'EduFlow Institute',
        logo: null,
        address: '',
        theme: 'light',
        academicYear: String(new Date().getFullYear()),
        semester: 'Spring',
        holidays: [],
      },
    },
  });
  console.log('Settings: default');

  console.log('\nSeed complete!');
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
