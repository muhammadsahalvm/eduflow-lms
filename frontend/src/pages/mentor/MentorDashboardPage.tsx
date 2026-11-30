import { CalendarCheck, ClipboardCheck, Users, BookOpen, Plus, Clock, CalendarDays } from "lucide-react"
import { Link } from "react-router-dom"
import { PageHeader } from "@/components/shared/PageHeader"
import { StatCard } from "@/components/shared/StatCard"
import { PageLoader } from "@/components/shared/PageLoader"
import { ErrorState } from "@/components/shared/ErrorState"
import { ClassSlotCard } from "@/components/shared/ClassSlotCard"
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card"
import { Badge } from "@/components/ui/badge"
import { Button } from "@/components/ui/button"
import { useApi } from "@/hooks/useApi"
import { formatDate, timeAgo } from "@/lib/format"
import type { Announcement, ClassSlot } from "@/lib/types"

interface MentorBatchRow {
  id: string
  name: string
  code: string
  classDays?: number[]
  classTime?: string | null
  course: { id: string; title: string; color: string | null }
  _count: { students: number }
}

interface UpcomingAssignment {
  id: string
  title: string
  dueDate: string | null
  batch: { name: string; code: string }
  _count: { submissions: number }
}

interface MentorProgressRow {
  batch: string
  course: string
  color: string | null
  progressPercent: number
}

interface MentorDashboardData {
  stats: {
    batches: number
    totalStudents: number
    todayAttendanceMarked: number
    pendingReviews: number
    pendingAssignments: number
  }
  batches: MentorBatchRow[]
  assignments: UpcomingAssignment[]
  announcements: Announcement[]
  progressData: MentorProgressRow[]
  todayClasses?: ClassSlot[]
  currentBatch?: ClassSlot | null
  nextBatch?: ClassSlot | null
}

const DAY_NAMES = [
  "Sunday",
  "Monday",
  "Tuesday",
  "Wednesday",
  "Thursday",
  "Friday",
  "Saturday",
]

const formatTimeLabel = (value: string) => {
  const match = /^(\d{1,2}):(\d{2})$/.exec(value.trim())
  if (!match) return "9:00 AM"
  const hour = Number(match[1])
  const minute = Number(match[2])
  return `${hour % 12 || 12}:${String(minute).padStart(2, "0")} ${hour >= 12 ? "PM" : "AM"}`
}

const slotFromBatch = (batch: MentorBatchRow, day: Date): ClassSlot => {
  const time = batch.classTime?.trim() || "09:00"
  const match = /^(\d{1,2}):(\d{2})$/.exec(time)
  const hour = match ? Number(match[1]) : 9
  const minute = match ? Number(match[2]) : 0
  const occursAt = new Date(day.getFullYear(), day.getMonth(), day.getDate(), hour, minute)
  return {
    batchId: batch.id,
    batchName: batch.name,
    batchCode: batch.code,
    courseTitle: batch.course.title,
    courseCode: null,
    date: `${day.getFullYear()}-${String(day.getMonth() + 1).padStart(2, "0")}-${String(day.getDate()).padStart(2, "0")}`,
    occursAt: occursAt.toISOString(),
    day: DAY_NAMES[day.getDay()],
    time,
    timeLabel: formatTimeLabel(time),
    studentCount: batch._count.students,
    mentorName: null,
    status: "ACTIVE",
  }
}

/** Fallback for older dashboard payloads without schedule fields. */
const buildSchedule = (batches: MentorBatchRow[]) => {
  const now = new Date()
  const todayClasses = batches
    .filter((batch) => (batch.classDays ?? []).includes(now.getDay()))
    .map((batch) => slotFromBatch(batch, now))
    .sort((a, b) => a.occursAt.localeCompare(b.occursAt))

  let nextBatch: ClassSlot | null = null
  for (let offset = 0; offset <= 60; offset += 1) {
    const day = new Date(now.getFullYear(), now.getMonth(), now.getDate() + offset)
    const candidates = batches
      .filter((batch) => (batch.classDays ?? []).includes(day.getDay()))
      .map((batch) => slotFromBatch(batch, day))
      .filter((slot) => offset > 0 || new Date(slot.occursAt) > now)
      .sort((a, b) => a.occursAt.localeCompare(b.occursAt))
    if (candidates.length > 0) {
      nextBatch = candidates[0]
      break
    }
  }

  return { todayClasses, currentBatch: todayClasses[0] ?? null, nextBatch }
}

export function MentorDashboardPage() {
  const { data, loading, error, refetch } = useApi<MentorDashboardData>("/mentor/dashboard")

  if (loading) return <PageLoader />
  if (error || !data) {
    return (
      <div className="space-y-6">
        <PageHeader title="Dashboard" description="Overview of your batches and classes." />
        <ErrorState message={error ?? "Dashboard could not be loaded."} onRetry={refetch} />
      </div>
    )
  }

  const {
    stats,
    batches,
    assignments,
    announcements,
    progressData,
    todayClasses: backendTodayClasses,
    currentBatch: backendCurrentBatch,
    nextBatch: backendNextBatch,
  } = data

  const fallback = buildSchedule(batches)
  const todayClasses = backendTodayClasses?.length ? backendTodayClasses : fallback.todayClasses
  const currentBatch =
    backendCurrentBatch !== undefined ? backendCurrentBatch : fallback.currentBatch
  const nextBatch = backendNextBatch !== undefined ? backendNextBatch : fallback.nextBatch
  const dayLabel = new Date().toLocaleDateString(undefined, {
    weekday: "long",
    day: "numeric",
    month: "short",
  })

  return (
    <div className="space-y-6">
      <PageHeader
        title="Dashboard"
        description="Overview of your batches, students and classes."
        actions={
          <Link to="/mentor/assignments">
            <Button>
              <Plus /> New assignment
            </Button>
          </Link>
        }
      />

      <Card className="overflow-hidden border-border">
        <CardHeader className="flex-row flex-wrap items-center justify-between gap-2 space-y-0 pb-3">
          <CardTitle className="flex items-center gap-2">
            <CalendarDays className="size-4 text-primary" />
            Classes
          </CardTitle>
          <Badge variant="secondary">{dayLabel}</Badge>
        </CardHeader>
        <CardContent className="space-y-4">
          <div className="grid gap-3 md:grid-cols-2">
            <ClassSlotCard
              label="Current class"
              slot={currentBatch}
              empty="No class running today."
            />
            <ClassSlotCard
              label="Next class"
              slot={nextBatch}
              empty="No upcoming class scheduled."
            />
          </div>
          {todayClasses.length > 0 ? (
            <div className="space-y-2">
              <p className="label-micro text-muted-foreground">Today&apos;s schedule</p>
              <ul className="space-y-2">
                {todayClasses.map((slot) => (
                  <li key={slot.batchId}>
                    <Link
                      to="/mentor/batches"
                      className="flex items-center gap-3 rounded-md border border-border bg-card px-3 py-2.5 transition-colors hover:border-primary/40"
                    >
                      <span className="flex shrink-0 items-center gap-1.5 rounded-md border border-border px-2.5 py-1.5 text-sm font-semibold">
                        <Clock className="size-3.5" />
                        {slot.timeLabel}
                      </span>
                      <span className="min-w-0 flex-1">
                        <span className="block truncate text-sm font-medium">
                          {slot.batchName}{" "}
                          <span className="text-xs font-normal text-muted-foreground">
                            ({slot.batchCode})
                          </span>
                        </span>
                        <span className="block truncate text-xs text-muted-foreground">
                          {slot.courseTitle}
                        </span>
                      </span>
                      <Badge variant="outline" className="shrink-0 rounded-full">
                        {slot.studentCount} student{slot.studentCount === 1 ? "" : "s"}
                      </Badge>
                    </Link>
                  </li>
                ))}
              </ul>
            </div>
          ) : null}
        </CardContent>
      </Card>

      <div className="stagger grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        <StatCard title="My Batches" value={stats.batches} icon={BookOpen} tone="neutral" hint="Assigned cohorts" to="/mentor/batches" />
        <StatCard title="Total Students" value={stats.totalStudents} icon={Users} tone="info" hint="Across your batches" to="/mentor/batches" />
        <StatCard
          title="Attendance Today"
          value={stats.todayAttendanceMarked}
          icon={CalendarCheck}
          tone="info"
          hint={stats.todayAttendanceMarked === 0 ? "Not marked yet" : "records saved"}
          to="/mentor/attendance"
        />
        <StatCard
          title="Pending Reviews"
          value={stats.pendingReviews}
          icon={ClipboardCheck}
          tone={stats.pendingReviews > 0 ? "warning" : "success"}
          hint={stats.pendingReviews === 0 ? "All caught up" : "submissions to grade"}
          to="/mentor/assignments"
        />
      </div>

      <div className="grid gap-4 lg:grid-cols-2">
        <Link to="/mentor/batches" className="group">
          <Card className="transition-colors group- group-hover:border-primary/40 group-">
            <CardHeader>
              <CardTitle>My Batches</CardTitle>
            </CardHeader>
          <CardContent>
            {batches.length === 0 ? (
              <p className="text-sm text-muted-foreground">No batches assigned yet.</p>
            ) : (
              <ul className="space-y-4">
                {batches.map((batch) => {
                  const progress =
                    progressData.find((p) => p.batch === batch.name)?.progressPercent ?? 0
                  return (
                    <li key={batch.id} className="space-y-2">
                      <div className="flex items-center justify-between gap-3">
                        <div className="min-w-0">
                          <p className="truncate text-sm font-medium">
                            <span
                              className="mr-2 inline-block size-2.5 rounded-full"
                              style={{ background: batch.course.color ?? "var(--color-info)" }}
                            />
                            {batch.name}
                          </p>
                          <p className="truncate text-xs text-muted-foreground">
                            {batch.course.title} · {batch.code}
                          </p>
                        </div>
                        <Badge variant="outline">
                          {batch._count.students} student{batch._count.students === 1 ? "" : "s"}
                        </Badge>
                      </div>
                      <div className="flex items-center gap-2">
                        <div className="h-2 flex-1 overflow-hidden rounded-full bg-muted">
                          <div className="h-full rounded-full bg-info" style={{ width: `${progress}%` }} />
                        </div>
                        <span className="text-xs font-bold text-info">{progress}%</span>
                      </div>
                    </li>
                  )
                })}
              </ul>
            )}
          </CardContent>
          </Card>
        </Link>

        <Link to="/mentor/assignments" className="group">
          <Card className="transition-colors group- group-hover:border-primary/40 group-">
            <CardHeader>
              <CardTitle>Upcoming Assignments</CardTitle>
            </CardHeader>
            <CardContent>
              {assignments.length === 0 ? (
                <p className="text-sm text-muted-foreground">No upcoming assignments.</p>
              ) : (
                <ul className="space-y-3">
                  {assignments.map((assignment) => (
                    <li key={assignment.id} className="flex items-center justify-between gap-3">
                      <div className="min-w-0">
                        <p className="truncate text-sm font-medium">{assignment.title}</p>
                        <p className="text-xs text-muted-foreground">
                          {assignment.batch.name} · {assignment._count.submissions} submissions
                        </p>
                      </div>
                      <div className="flex shrink-0 flex-col items-end gap-1">
                        <Badge variant="outline">{formatDate(assignment.dueDate)}</Badge>
                      </div>
                    </li>
                  ))}
                </ul>
              )}
            </CardContent>
          </Card>
        </Link>
      </div>

      <Link to="/mentor/announcements" className="group">
        <Card className="transition-colors group- group-hover:border-primary/40 group-">
          <CardHeader>
            <CardTitle>Recent Announcements</CardTitle>
          </CardHeader>
          <CardContent>
            {announcements.length === 0 ? (
              <p className="text-sm text-muted-foreground">No announcements yet.</p>
            ) : (
              <ul className="space-y-3">
                {announcements.map((announcement) => (
                  <li key={announcement.id} className="flex items-start justify-between gap-3">
                    <div className="min-w-0">
                      <p className="truncate text-sm font-medium">{announcement.title}</p>
                      <p className="line-clamp-2 text-xs text-muted-foreground">
                        {announcement.content}
                      </p>
                    </div>
                    <div className="flex shrink-0 flex-col items-end gap-1">
                      <Badge variant="secondary">{announcement.target}</Badge>
                      <span className="text-xs text-muted-foreground">
                        {timeAgo(announcement.publishedAt ?? announcement.createdAt)}
                      </span>
                    </div>
                  </li>
                ))}
              </ul>
            )}
          </CardContent>
        </Card>
      </Link>
    </div>
  )
}
