export const ROLES = {
  ADMIN: 'ADMIN',
  MENTOR: 'MENTOR',
  STUDENT: 'STUDENT',
} as const;

export type Role = (typeof ROLES)[keyof typeof ROLES];

export const USER_STATUS = {
  ACTIVE: 'ACTIVE',
  ON_HOLD: 'ON_HOLD',
  DISCONTINUED: 'DISCONTINUED',
  SUSPENDED: 'SUSPENDED',
  INACTIVE: 'INACTIVE',
} as const;

export type UserStatus = (typeof USER_STATUS)[keyof typeof USER_STATUS];

/**
 * Student statuses that block sign-in. ON_HOLD pauses an account without
 * deleting anything; DISCONTINUED ends the student's time with the institute.
 */
export const BLOCKING_USER_STATUSES: string[] = [
  USER_STATUS.ON_HOLD,
  USER_STATUS.DISCONTINUED,
  USER_STATUS.SUSPENDED,
  USER_STATUS.INACTIVE,
];

/** Statuses an admin can pick from the quick status control. */
export const SELECTABLE_USER_STATUSES = [
  USER_STATUS.ACTIVE,
  USER_STATUS.ON_HOLD,
  USER_STATUS.DISCONTINUED,
] as const;

/** Human labels used by notifications and API messages. */
export const USER_STATUS_LABELS: Record<string, string> = {
  ACTIVE: 'Active',
  ON_HOLD: 'On hold',
  DISCONTINUED: 'Discontinued',
  SUSPENDED: 'Suspended',
  INACTIVE: 'Inactive',
};

export const GENDERS = {
  MALE: 'MALE',
  FEMALE: 'FEMALE',
  OTHER: 'OTHER',
} as const;

export type Gender = (typeof GENDERS)[keyof typeof GENDERS];

export const BATCH_STATUS = {
  ACTIVE: 'ACTIVE',
  COMPLETED: 'COMPLETED',
  ARCHIVED: 'ARCHIVED',
} as const;

export type BatchStatus = (typeof BATCH_STATUS)[keyof typeof BATCH_STATUS];

export const ATTENDANCE_STATUS = {
  PRESENT: 'PRESENT',
  ABSENT: 'ABSENT',
  LATE: 'LATE',
  LEAVE: 'LEAVE',
} as const;

export type AttendanceStatus = (typeof ATTENDANCE_STATUS)[keyof typeof ATTENDANCE_STATUS];

export const ASSIGNMENT_STATUS = {
  DRAFT: 'DRAFT',
  PUBLISHED: 'PUBLISHED',
  CLOSED: 'CLOSED',
  ARCHIVED: 'ARCHIVED',
} as const;

export type AssignmentStatus = (typeof ASSIGNMENT_STATUS)[keyof typeof ASSIGNMENT_STATUS];

export const SUBMISSION_STATUS = {
  PENDING: 'PENDING',
  SUBMITTED: 'SUBMITTED',
  APPROVED: 'APPROVED',
  REJECTED: 'REJECTED',
} as const;

export type SubmissionStatus = (typeof SUBMISSION_STATUS)[keyof typeof SUBMISSION_STATUS];

export const ANNOUNCEMENT_TARGET = {
  ALL: 'ALL',
  BATCH: 'BATCH',
  STUDENT: 'STUDENT',
} as const;

export type AnnouncementTarget = (typeof ANNOUNCEMENT_TARGET)[keyof typeof ANNOUNCEMENT_TARGET];

export const NOTIFICATION_TYPE = {
  ASSIGNMENT_REMINDER: 'ASSIGNMENT_REMINDER',
  ATTENDANCE_ALERT: 'ATTENDANCE_ALERT',
  ANNOUNCEMENT: 'ANNOUNCEMENT',
  MESSAGE: 'MESSAGE',
  GRADING: 'GRADING',
  FEE: 'FEE',
  SYSTEM: 'SYSTEM',
} as const;

export type NotificationType = (typeof NOTIFICATION_TYPE)[keyof typeof NOTIFICATION_TYPE];

export const ACTIVITY_TYPE = {
  LOGIN: 'LOGIN',
  LOGOUT: 'LOGOUT',
  CREATE: 'CREATE',
  UPDATE: 'UPDATE',
  DELETE: 'DELETE',
  UPLOAD: 'UPLOAD',
  MARK_ATTENDANCE: 'MARK_ATTENDANCE',
  SUBMIT_ASSIGNMENT: 'SUBMIT_ASSIGNMENT',
  GRADE_ASSIGNMENT: 'GRADE_ASSIGNMENT',
  ENROLL: 'ENROLL',
  RESET_PASSWORD: 'RESET_PASSWORD',
  SET_FEE: 'SET_FEE',
  RECORD_PAYMENT: 'RECORD_PAYMENT',
  GRANT_ACCESS: 'GRANT_ACCESS',
  REVOKE_ACCESS: 'REVOKE_ACCESS',
} as const;

export type ActivityType = (typeof ACTIVITY_TYPE)[keyof typeof ACTIVITY_TYPE];

export const PAYMENT_METHODS = {
  CASH: 'CASH',
  UPI: 'UPI',
  CARD: 'CARD',
  BANK_TRANSFER: 'BANK_TRANSFER',
  CHEQUE: 'CHEQUE',
  OTHER: 'OTHER',
} as const;

export type PaymentMethod = (typeof PAYMENT_METHODS)[keyof typeof PAYMENT_METHODS];

export const VIDEO_PROVIDERS = {
  DIRECT: 'DIRECT',
  GOOGLE_DRIVE: 'GOOGLE_DRIVE',
  YOUTUBE: 'YOUTUBE',
} as const;

export type VideoProvider = (typeof VIDEO_PROVIDERS)[keyof typeof VIDEO_PROVIDERS];

/**
 * Every course ends with the same four career milestones. They are provisioned
 * automatically so admins only have to add the lesson content (videos, files)
 * inside them. `STANDARD` is a normal teaching module.
 */
export const MODULE_KIND = {
  STANDARD: 'STANDARD',
  PROJECT_PRESENTATION: 'PROJECT_PRESENTATION',
  MOCK_INTERVIEW: 'MOCK_INTERVIEW',
  CAREER_EVALUATION: 'CAREER_EVALUATION',
  INTERNSHIP: 'INTERNSHIP',
} as const;

export type ModuleKind = (typeof MODULE_KIND)[keyof typeof MODULE_KIND];

export const CAREER_MILESTONES: {
  kind: ModuleKind;
  title: string;
  description: string;
}[] = [
  {
    kind: MODULE_KIND.PROJECT_PRESENTATION,
    title: 'Project Presentation',
    description:
      'Showcase your capstone project to mentors and peers with a live demo and walkthrough.',
  },
  {
    kind: MODULE_KIND.MOCK_INTERVIEW,
    title: 'Mock Interview',
    description:
      'Practise technical and HR interviews with structured feedback from your mentor.',
  },
  {
    kind: MODULE_KIND.CAREER_EVALUATION,
    title: 'Career Evaluation Program',
    description:
      'A guided assessment of your strengths, goals and readiness for the job market.',
  },
  {
    kind: MODULE_KIND.INTERNSHIP,
    title: 'Internship',
    description:
      'Apply your skills in a real workplace and log your internship deliverables here.',
  },
];
