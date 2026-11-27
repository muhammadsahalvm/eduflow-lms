import {
  Activity,
  BookOpen,
  BookPlus,
  ClipboardCheck,
  FileSpreadsheet,
  Library,
  PackagePlus,
  Plus,
  UserCheck,
  UserPlus,
  Users,
} from "lucide-react"
import type { LucideIcon } from "lucide-react"
import { Link } from "react-router-dom"
import { PageHeader } from "@/components/shared/PageHeader"
import { StatCard } from "@/components/shared/StatCard"
import { PageLoader } from "@/components/shared/PageLoader"
import { ErrorState } from "@/components/shared/ErrorState"
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card"
import { Button } from "@/components/ui/button"
import { useApi } from "@/hooks/useApi"
import { fullName, timeAgo } from "@/lib/format"
import { cn } from "@/lib/utils"
import { attendanceProgress, nextAction } from "@/lib/student-record"
import type { DashboardStats, Student } from "@/lib/types"

interface DashboardActivity {
  id: string
  type: string
  action: string
  createdAt: string
  user: { firstName: string; lastName: string; role: string } | null
}

interface AdminDashboardData {
  stats: DashboardStats
  recentActivities: DashboardActivity[]
}

const ACTIVITY_STYLES: Record<string, { icon: LucideIcon; className: string }> = {
  LOGIN: { icon: Activity, className: "bg-positive-soft text-positive dark:text-positive" },
  CREATE: { icon: Plus, className: "bg-primary/10 text-primary" },
  UPDATE: { icon: ClipboardCheck, className: "bg-info-soft text-info dark:text-info" },
  DELETE: { icon: UserCheck, className: "bg-negative-soft text-negative dark:text-negative" },
}

const quickActions = [
  { label: "Add Student", sub: "Enroll learner", icon: UserPlus, to: "/admin/students" },
  { label: "Create Batch", sub: "Setup cohort", icon: PackagePlus, to: "/admin/batches" },
  { label: "New Course", sub: "Curriculum draft", icon: BookPlus, to: "/admin/courses" },
  { label: "Ledger Export", sub: "PDF / XLSX data", icon: FileSpreadsheet, to: "/admin/reports" },
]

export function AdminDashboardPage() {
  const { data, loading, error, refetch } = useApi<AdminDashboardData>("/admin/dashboard")
  const roster = useApi<Student[]>("/admin/students?limit=5")

  if (loading) return <PageLoader />
  if (error || !data) {
    return (
      <div className="space-y-6">
        <PageHeader title="Dashboard" description="Overview of the institution." />
        <ErrorState message={error ?? "Dashboard could not be loaded."} onRetry={refetch} />
      </div>
    )
  }

  const { stats, recentActivities } = data

  return (
    <div className="animate-page space-y-6">
      <PageHeader
        title="Institution Dashboard"
        description="Records for students, mentors, batches and courses."
        actions={
          <Link to="/admin/students">
            <Button>
              <Plus /> Add student
            </Button>
          </Link>
        }
      />

      <div className="stagger grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        <StatCard
          title="Total Students"
          value={stats.totalStudents}
          icon={Users}
          tone="primary"
          hint="Across all active cohorts"
          to="/admin/students"
        />
        <StatCard
          title="Total Mentors"
          value={stats.totalMentors}
          icon={UserCheck}
          tone="neutral"
          hint="On faculty"
          to="/admin/mentors"
        />
        <StatCard
          title="Batches"
          value={stats.totalBatches}
          icon={BookOpen}
          tone="neutral"
          hint="Cohorts on record"
          to="/admin/batches"
        />
        <StatCard
          title="Courses"
          value={stats.totalCourses}
          icon={Library}
          tone="neutral"
          hint="Curriculum catalog"
          to="/admin/courses"
        />
      </div>

      <div className="grid gap-4 lg:grid-cols-3">
        <Card className="lg:col-span-2">
          <CardHeader className="flex-row flex-wrap items-center justify-between gap-2 space-y-0 pb-3">
            <CardTitle>Student records</CardTitle>
            <Link to="/admin/students" className="text-xs text-muted-foreground hover:text-foreground">
              Open roster
            </Link>
          </CardHeader>
          <CardContent>
            {roster.loading ? (
              <p className="text-sm text-muted-foreground">Loading student records…</p>
            ) : roster.error ? (
              <p className="text-sm text-muted-foreground">Student records could not be loaded.</p>
            ) : !roster.data || roster.data.length === 0 ? (
              <p className="text-sm text-muted-foreground">No students yet.</p>
            ) : (
              <div className="divide-y divide-border">
                {roster.data.map((student) => (
                  <div
                    key={student.id}
                    className="grid grid-cols-[minmax(0,1fr)_auto] items-center gap-x-4 gap-y-1 py-3"
                  >
                    <div className="min-w-0">
                      <p className="truncate text-sm font-medium">
                        {fullName(student.user.firstName, student.user.lastName)}
                      </p>
                      <p className="truncate text-xs text-muted-foreground">{student.user.email}</p>
                    </div>
                    <span className="text-xs text-muted-foreground">{student.batch?.name ?? "No batch"}</span>
                    <div className="flex items-baseline gap-2">
                      <span className="stat-value text-info">{attendanceProgress(student)}%</span>
                      <span className="text-xs text-muted-foreground">attendance</span>
                    </div>
                    <span className="text-xs text-muted-foreground">{nextAction(student)}</span>
                  </div>
                ))}
              </div>
            )}
          </CardContent>
        </Card>

        <Card className="lg:col-span-1">
          <CardHeader className="flex-row flex-wrap items-center justify-between gap-2 space-y-0 pb-3">
            <CardTitle>Direct Dispatch</CardTitle>
            <span className="text-xs font-bold  text-muted-foreground">
              Quick actions
            </span>
          </CardHeader>
          <CardContent className="divide-y divide-border px-0 py-0">
            {quickActions.map((action) => (
              <Link
                key={action.to}
                to={action.to}
                className="group flex items-center gap-3 px-4 py-2.5 transition-colors hover:bg-muted/40"
              >
                <action.icon className="size-4 shrink-0 text-muted-foreground" />
                <span className="min-w-0 flex-1 truncate text-sm font-medium">{action.label}</span>
                <span className="shrink-0 text-xs text-muted-foreground">{action.sub}</span>
              </Link>
            ))}
          </CardContent>
        </Card>
      </div>

      <div className="grid gap-4 lg:grid-cols-3">
        <Link to="/admin/activity" className="group lg:col-span-2">
          <Card className="h-full transition-colors group- group-hover:border-primary/40 group-">
            <CardHeader className="flex-row flex-wrap items-center justify-between gap-2 space-y-0 pb-3">
              <CardTitle>Operational Audit Log</CardTitle>
              <span className="text-xs text-muted-foreground">Recent entries</span>
            </CardHeader>
            <CardContent className="space-y-1">
              {recentActivities.length === 0 ? (
                <p className="text-sm text-muted-foreground">No recent activity.</p>
              ) : (
                recentActivities.slice(0, 6).map((activity) => {
                  const activityStyle = ACTIVITY_STYLES[activity.type] ?? {
                    icon: Activity,
                    className: "bg-neutral-soft text-neutral dark:text-neutral",
                  }
                  return (
                    <div
                      key={activity.id}
                      className="flex items-center justify-between gap-3 rounded-md px-2 py-2.5 transition-colors hover:bg-muted/40"
                    >
                      <div className="flex min-w-0 items-center gap-3">
                        <span className={cn("flex size-8 shrink-0 items-center justify-center rounded-md", activityStyle.className)}>
                          <activityStyle.icon className="size-4" />
                        </span>
                        <div className="min-w-0">
                          <p className="truncate text-sm font-medium">{activity.action}</p>
                          <p className="truncate text-xs text-muted-foreground">
                            {activity.user
                              ? `${activity.user.firstName} ${activity.user.lastName} · ${activity.user.role.toLowerCase()}`
                              : "System"}
                          </p>
                        </div>
                      </div>
                      <span className="shrink-0 text-xs text-muted-foreground">
                        {timeAgo(activity.createdAt)}
                      </span>
                    </div>
                  )
                })
              )}
            </CardContent>
          </Card>
        </Link>

        <Card className="lg:col-span-1">
          <CardHeader className="pb-3">
            <CardTitle>Institution Health</CardTitle>
          </CardHeader>
          <CardContent className="flex h-full flex-col justify-between gap-5">
            <div className="space-y-4">
              <div>
                <div className="mb-1.5 flex items-center justify-between text-sm">
                  <span className="text-muted-foreground">Assignments submitted</span>
                  <span className="font-semibold">
                    {stats.assignmentSubmissionCount} ({stats.assignmentSubmissionRate}%)
                  </span>
                </div>
                <div className="h-1.5 overflow-hidden rounded-full bg-muted">
                  <div
                    className="h-full rounded-full bg-info transition-colors"
                    style={{ width: `${stats.assignmentSubmissionRate}%` }}
                  />
                </div>
              </div>
              <div>
                <div className="mb-1.5 flex items-center justify-between text-sm">
                  <span className="text-muted-foreground">Submissions graded</span>
                  <span className="font-semibold">{stats.submissionGradingRate}%</span>
                </div>
                <div className="h-1.5 overflow-hidden rounded-full bg-muted">
                  <div
                    className="h-full rounded-full bg-info transition-colors"
                    style={{ width: `${stats.submissionGradingRate}%` }}
                  />
                </div>
              </div>
            </div>
            <div className="flex items-center justify-between rounded-md border border-border bg-muted/40 px-3 py-2.5">
              <span className="text-sm text-muted-foreground">Attendance today</span>
              <span className="text-sm font-bold">{stats.todayAttendance} records</span>
            </div>
          </CardContent>
        </Card>
      </div>
    </div>
  )
}