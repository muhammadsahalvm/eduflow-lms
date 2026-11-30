const DAY_NAMES = [
  'Sunday',
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
];

const WEEKDAY_CODES = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

// Vercel runs in UTC. The institute timetable is local, so date arithmetic is
// done in the configured timezone instead of the server's timezone.
const INSTITUTE_TIMEZONE = process.env.EDUFLOW_TIMEZONE || 'Asia/Kolkata';

type ScheduleBatch = {
  id: string;
  name: string;
  code: string;
  courseId: string;
  startDate: Date | string | null;
  endDate: Date | string | null;
  classDays: number[];
  classTime: string | null;
  status?: string;
  capacity?: number;
  course?: { title?: string; code?: string | null; color?: string | null } | null;
  mentor?: {
    user?: { firstName?: string; lastName?: string } | null;
  } | null;
  _count?: { students?: number } | null;
};

export type ClassSlot = {
  batchId: string;
  batchName: string;
  batchCode: string;
  courseTitle: string;
  courseCode: string | null;
  date: string;
  occursAt: string;
  day: string;
  time: string;
  timeLabel: string;
  studentCount: number;
  mentorName: string | null;
  status: string;
};

type ZonedParts = {
  year: number;
  month: number;
  day: number;
  weekday: number;
  hour: number;
  minute: number;
};

const pad = (value: number) => String(value).padStart(2, '0');

const zonedParts = (date: Date): ZonedParts => {
  const parts = new Intl.DateTimeFormat('en-US', {
    timeZone: INSTITUTE_TIMEZONE,
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
    weekday: 'short',
    hour: '2-digit',
    minute: '2-digit',
    hourCycle: 'h23',
  }).formatToParts(date);
  const values = Object.fromEntries(
    parts.map((part) => [part.type, part.value]),
  ) as Record<string, string>;
  const weekday = WEEKDAY_CODES.indexOf(values.weekday ?? 'Sun');
  return {
    year: Number(values.year),
    month: Number(values.month),
    day: Number(values.day),
    weekday: weekday < 0 ? 0 : weekday,
    hour: Number(values.hour ?? 0),
    minute: Number(values.minute ?? 0),
  };
};

const dateKey = (parts: ZonedParts) =>
  `${parts.year}-${pad(parts.month)}-${pad(parts.day)}`;

const localTimeToUtc = (parts: ZonedParts, hour: number, minute: number) => {
  const utcGuess = Date.UTC(parts.year, parts.month - 1, parts.day, hour, minute);
  const guessParts = zonedParts(new Date(utcGuess));
  const guessAsUtc = Date.UTC(
    guessParts.year,
    guessParts.month - 1,
    guessParts.day,
    guessParts.hour,
    guessParts.minute,
  );
  return new Date(utcGuess - (guessAsUtc - utcGuess));
};

const parseTime = (value: string | null | undefined) => {
  const match = /^(\d{1,2}):(\d{2})$/.exec((value ?? '').trim());
  if (!match) return { hour: 9, minute: 0 };
  const hour = Number(match[1]);
  const minute = Number(match[2]);
  if (hour > 23 || minute > 59) return { hour: 9, minute: 0 };
  return { hour, minute };
};

const timeLabel = (hour: number, minute: number) => {
  const suffix = hour >= 12 ? 'PM' : 'AM';
  const displayHour = hour % 12 || 12;
  return `${displayHour}:${String(minute).padStart(2, '0')} ${suffix}`;
};

const withinRange = (day: ZonedParts, batch: ScheduleBatch) => {
  const key = dateKey(day);
  if (batch.startDate) {
    const start = dateKey(zonedParts(new Date(batch.startDate)));
    if (key < start) return false;
  }
  if (batch.endDate) {
    const end = dateKey(zonedParts(new Date(batch.endDate)));
    if (key > end) return false;
  }
  return true;
};

const slotForDate = (batch: ScheduleBatch, day: ZonedParts): ClassSlot | null => {
  if (!batch.classDays?.includes(day.weekday)) return null;
  if (!withinRange(day, batch)) return null;
  const { hour, minute } = parseTime(batch.classTime);
  const occursAt = localTimeToUtc(day, hour, minute);
  const mentorName = batch.mentor?.user
    ? [batch.mentor.user.firstName, batch.mentor.user.lastName].filter(Boolean).join(' ')
    : null;

  return {
    batchId: batch.id,
    batchName: batch.name,
    batchCode: batch.code,
    courseTitle: batch.course?.title ?? 'Course',
    courseCode: batch.course?.code ?? null,
    date: dateKey(day),
    occursAt: occursAt.toISOString(),
    day: DAY_NAMES[day.weekday],
    time: batch.classTime?.trim() || '09:00',
    timeLabel: timeLabel(hour, minute),
    studentCount: batch._count?.students ?? 0,
    mentorName: mentorName || null,
    status: batch.status ?? 'ACTIVE',
  };
};

const dayAtOffset = (parts: ZonedParts, offset: number): ZonedParts => {
  const cursor = new Date(Date.UTC(parts.year, parts.month - 1, parts.day + offset));
  return {
    year: cursor.getUTCFullYear(),
    month: cursor.getUTCMonth() + 1,
    day: cursor.getUTCDate(),
    weekday: cursor.getUTCDay(),
    hour: 0,
    minute: 0,
  };
};

export const todaysClass = (batch: ScheduleBatch | null | undefined, now = new Date()) =>
  batch ? slotForDate(batch, zonedParts(now)) : null;

export const nextClass = (batch: ScheduleBatch | null | undefined, now = new Date()) => {
  if (!batch) return null;
  const today = zonedParts(now);
  for (let offset = 0; offset <= 60; offset += 1) {
    const slot = slotForDate(batch, dayAtOffset(today, offset));
    if (!slot) continue;
    if (offset === 0 && new Date(slot.occursAt) <= now) continue;
    return slot;
  }
  return null;
};

export const scheduleForBatch = (batch: ScheduleBatch | null | undefined, now = new Date()) => ({
  currentBatch: todaysClass(batch, now),
  nextBatch: nextClass(batch, now),
});

export const scheduleForBatches = (batches: ScheduleBatch[], now = new Date()) => {
  const todayClasses = batches
    .map((batch) => todaysClass(batch, now))
    .filter((slot): slot is ClassSlot => slot !== null)
    .sort((a, b) => a.occursAt.localeCompare(b.occursAt));

  const upcoming = batches
    .map((batch) => nextClass(batch, now))
    .filter((slot): slot is ClassSlot => slot !== null)
    .sort((a, b) => a.occursAt.localeCompare(b.occursAt));

  return {
    todayClasses,
    currentBatch: todayClasses[0] ?? null,
    nextBatch: upcoming[0] ?? null,
  };
};
