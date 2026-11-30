import { CalendarCheck, CalendarDays, GraduationCap, TrendingUp } from "lucide-react"
import { PageHeader } from "@/components/shared/PageHeader"
import { ClassSlotCard } from "@/components/shared/ClassSlotCard"
import { StatCard } from "@/components/shared/StatCard"
import { PageLoader } from "@/components/shared/PageLoader"
import { ErrorState } from "@/components/shared/ErrorState"
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card"
import { Badge } from "@/components/ui/badge"
import { StatusBadge } from "@/components/shared/StatusBadge"
import { useApi } from "@/hooks/useApi"
import { formatDate, timeAgo } from "@/lib/format"
import type { ClassSlot } from "@/lib/types"

interface StudentUpcomingAssignment {
  id: string
  title: string
  dueDate: string | null
  batch: { name: string }
  mySubmission: { id: string; status: string } | null
}

interface StudentNotice {
  id: string
  title: string
  content: string
  target: string
  publishedAt: string | null
}

interface StudentDashboardData {
  batch: { id: string; name: string; code: string } | null
  stats: {
    attendancePercent: number
    attendanceToday: string | null
    courseProgressPercent: number
    upcomingAssignments: number
    averageMarks: number
  }
  upcomingAssignments: StudentUpcomingAssignment[]
  recentNotices: StudentNotice[]
  latestMarks: { id: string; marks: number; assignment: { title: string; maxMarks: number } }[]
  courseProgress: { courseId: string; title: string; color: string | null; progressPercent: number }[]
  currentBatch: ClassSlot | null
  nextBatch: ClassSlot | null
}

const todayLabel = (status: string | null) => {
  switch (status) {
    case "PRESENT":
      return "Present"
    case "LATE":
      return "Late"
    case "ABSENT":
      return "Absent"
    case "LEAVE":
      return "On leave"
    default:
      return "Not set"
  }
}

export function StudentDashboardPage() {
  const { data, loading, error, refetch } = useApi<StudentDashboardData>("/student/dashboard")

  if (loading) return <PageLoader />
  if (error || !data) {
    return (
      <div className="space-y-6">
        <PageHeader title="Dashboard" description="Your learning overview." />
        <ErrorState message={error ?? "Dashboard could not be loaded."} onRetry={refetch} />
      </div>
    )
  }

  const {
    batch,
    stats,
    upcomingAssignments,
    recentNotices,
    latestMarks,
    courseProgress,
    currentBatch,
    nextBatch,
  } = data
  const leadCourse = courseProgress[0]
  const leadAssignment = upcomingAssignments[0]
  const noActivity = recentNotices.length === 0 && latestMarks.length === 0

  return (
    <div className="space-y-6">
      <PageHeader
        title="Dashboard"
        description={batch ? `${batch.name} (${batch.code})` : "Your learning overview."}
      />

      <div className="stagger grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        <StatCard title="Attendance" value={`${stats.attendancePercent}%`} icon={CalendarCheck} tone="info" hint="Overall rate" to="/student/attendance" />
        <StatCard
          title="Attendance Today"
          value={todayLabel(stats.attendanceToday)}
          icon={CalendarCheck}
          tone="info"
          hint="Today"
        />
        <StatCard
          title="Course Progress"
          value={`${stats.courseProgressPercent}%`}
          icon={GraduationCap}
          tone="info"
          hint="Across courses"
          to="/student/courses"
        />
        <StatCard
          title="Average Marks"
          value={stats.averageMarks}
          icon={TrendingUp}
          tone="info"
          hint={`${stats.upcomingAssignments} upcoming assignment${stats.upcomingAssignments === 1 ? "" : "s"}`}
          to="/student/assignments"
        />
      </div>

      <Card>
        <CardHeader className="pb-3">
          <CardTitle className="flex items-center gap-2">
            <CalendarDays className="size-4 text-primary" />
            Classes
          </CardTitle>
        </CardHeader>
        <CardContent>
          <div className="grid gap-3 md:grid-cols-2">
            <ClassSlotCard
              label="Today's class"
              slot={currentBatch}
              empty="No class scheduled today."
            />
            <ClassSlotCard
              label="Next class"
              slot={nextBatch}
              empty="No upcoming class scheduled."
            />
          </div>
        </CardContent>
      </Card>

      <Card>
        <CardHeader className="flex-row flex-wrap items-center justify-between gap-2 space-y-0 pb-4">
          <CardTitle>Current record</CardTitle>
          {leadAssignment ? (
            <span className="text-xs text-muted-foreground">
              Due {formatDate(leadAssignment.dueDate)}
            </span>
          ) : null}
        </CardHeader>
        <CardContent>
          {!leadCourse && !leadAssignment ? (
            <p className="text-sm text-muted-foreground">
              Your course and assignment records will appear here once your batch is enrolled.
            </p>
          ) : (
            <div className="grid gap-6 md:grid-cols-2">
              <div className="space-y-3">
                <p className="label-micro text-muted-foreground">Course</p>
                {leadCourse ? (
                  <>
                    <p className="text-lg font-medium">{leadCourse.title}</p>
                    <div className="flex items-baseline gap-2">
                      <span className="stat-value text-info">{leadCourse.progressPercent}%</span>
                      <span className="text-sm text-muted-foreground">completed</span>
                    </div>
                    <div className="h-2 overflow-hidden rounded-full bg-muted">
                      <div
                        className="h-full rounded-full bg-info"
                        style={{ width: `${leadCourse.progressPercent}%` }}
                      />
                    </div>
                  </>
                ) : (
                  <p className="text-sm text-muted-foreground">No enrolled course yet.</p>
                )}
              </div>
              <div className="space-y-3">
                <p className="label-micro text-muted-foreground">Next assignment</p>
                {leadAssignment ? (
                  <>
                    <p className="text-lg font-medium">{leadAssignment.title}</p>
                    <div className="flex flex-wrap items-center gap-2">
                      {leadAssignment.mySubmission ? (
                        <StatusBadge status="SUBMITTED" />
                      ) : (
                        <StatusBadge status="PENDING" />
                      )}
                      <Badge variant="outline">{formatDate(leadAssignment.dueDate)}</Badge>
                    </div>
                  </>
                ) : (
                  <p className="text-sm text-muted-foreground">No assignment due in your batch.</p>
                )}
              </div>
            </div>
          )}
        </CardContent>
      </Card>

      <Card>
        <CardHeader>
          <CardTitle>Activity</CardTitle>
        </CardHeader>
        <CardContent>
          {noActivity ? (
            <p className="text-sm text-muted-foreground">No marks or notices yet.</p>
          ) : (
            <div className="grid gap-6 lg:grid-cols-2">
              <section className="space-y-3">
                <p className="label-micro text-muted-foreground">Latest marks</p>
                {latestMarks.length === 0 ? (
                  <p className="text-sm text-muted-foreground">No graded work yet.</p>
                ) : (
                  <ul className="space-y-3">
                    {latestMarks.map((submission) => (
                      <li key={submission.id} className="flex items-center justify-between gap-3">
                        <p className="truncate text-sm font-medium">{submission.assignment.title}</p>
                        <Badge variant="outline">
                          {submission.marks}/{submission.assignment.maxMarks}
                        </Badge>
                      </li>
                    ))}
                  </ul>
                )}
              </section>
              <section className="space-y-3">
                <p className="label-micro text-muted-foreground">Notices</p>
                {recentNotices.length === 0 ? (
                  <p className="text-sm text-muted-foreground">No notices yet.</p>
                ) : (
                  <ul className="space-y-3">
                    {recentNotices.map((notice) => (
                      <li key={notice.id} className="space-y-1">
                        <p className="truncate text-sm font-medium">{notice.title}</p>
                        <p className="line-clamp-2 text-xs text-muted-foreground">{notice.content}</p>
                        <p className="text-xs text-muted-foreground">{timeAgo(notice.publishedAt)}</p>
                      </li>
                    ))}
                  </ul>
                )}
              </section>
            </div>
          )}
        </CardContent>
      </Card>
    </div>
  )
}
