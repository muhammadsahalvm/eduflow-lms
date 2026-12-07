import { useEffect, useMemo, useState } from "react"
import {
  BookOpen,
  BookPlus,
  Bell,
  CalendarDays,
  ChevronLeft,
  ChevronRight,
  CircleCheck,
  Clock3,
  FileSpreadsheet,
  Library,
  PackagePlus,
  TrendingUp,
  UserCheck,
  UserPlus,
  Users,
  UsersRound,
  Wallet,
} from "lucide-react"
import {
  Area,
  AreaChart,
  CartesianGrid,
  Cell,
  Pie,
  PieChart,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from "recharts"
import { Link } from "react-router-dom"
import { PageHeader } from "@/components/shared/PageHeader"
import { StatCard } from "@/components/shared/StatCard"
import { PageLoader } from "@/components/shared/PageLoader"
import { ErrorState } from "@/components/shared/ErrorState"
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card"
import { Button } from "@/components/ui/button"
import { useApi } from "@/hooks/useApi"
import { api, getErrorMessage } from "@/lib/api"
import { formatMoney, timeAgo } from "@/lib/format"
import type { Batch, DashboardStats, FeeOverview } from "@/lib/types"

type EnrollmentPeriod = "weekly" | "monthly" | "yearly"
type FetchableEnrollmentPeriod = Exclude<EnrollmentPeriod, "monthly">

interface StudentTrendPoint {
  month: string
  students: number
}

interface StudentDateRow {
  createdAt: string
}

interface StudentListPage {
  data: StudentDateRow[]
  meta?: { totalPages: number }
}

interface BatchAttendanceStatus {
  success: boolean
  data: { marked: boolean }
}

interface AdminNotification {
  id: string
  title: string
  body: string
  type: string
  isRead: boolean
  link: string | null
  createdAt: string
}

interface AdminDashboardData {
  stats: DashboardStats & FeeOverview
  charts: { studentChart: StudentTrendPoint[] }
}

interface BatchReport {
  rows: { course: string; students: number }[]
}

interface CourseSlice {
  name: string
  students: number
}

const QUICK_ACTIONS = [
  { label: "Add student", icon: UserPlus, to: "/admin/students", tone: "bg-positive-soft text-positive" },
  { label: "Create batch", icon: PackagePlus, to: "/admin/batches", tone: "bg-caution-soft text-caution" },
  { label: "New course", icon: BookPlus, to: "/admin/courses", tone: "bg-primary/10 text-primary" },
  { label: "Ledger export", icon: FileSpreadsheet, to: "/admin/reports", tone: "bg-info-soft text-info" },
]

const COURSE_COLORS = ["#ED1965", "#15B981", "#1687FF", "#F2A900", "#A550FF", "#F47542"]
const STUDENT_PAGE_SIZE = 100
const formatRupees = (amount: number) => `₹${formatMoney(amount)}`

const dateKey = (date: Date) =>
  `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, "0")}-${String(date.getDate()).padStart(2, "0")}`

async function fetchStudentDates(period: FetchableEnrollmentPeriod, signal: AbortSignal) {
  const now = new Date()
  const cutoff =
    period === "weekly"
      ? new Date(now.getFullYear(), now.getMonth(), now.getDate() - 6)
      : new Date(now.getFullYear(), now.getMonth() - 11, 1)
  const dates: string[] = []
  let page = 1
  let totalPages = 1

  while (page <= totalPages) {
    const response = await api.get<StudentListPage>("/admin/students", {
      params: { page, limit: STUDENT_PAGE_SIZE, sortOrder: "desc" },
      signal,
    })
    const rows = response.data.data
    totalPages = response.data.meta?.totalPages ?? 1
    dates.push(...rows.map((student) => student.createdAt))
    const oldestOnPage = rows.at(-1)?.createdAt
    if (!oldestOnPage || new Date(oldestOnPage) < cutoff) break
    page += 1
  }

  return dates
}

function buildEnrollmentTrend(period: FetchableEnrollmentPeriod, dates: string[]): StudentTrendPoint[] {
  const now = new Date()
  const buckets = period === "weekly"
    ? Array.from({ length: 7 }, (_, index) => {
        const date = new Date(now.getFullYear(), now.getMonth(), now.getDate() - 6 + index)
        return { key: dateKey(date), month: new Intl.DateTimeFormat(undefined, { weekday: "short" }).format(date) }
      })
    : Array.from({ length: 12 }, (_, index) => {
        const date = new Date(now.getFullYear(), now.getMonth() - 11 + index, 1)
        return {
          key: `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, "0")}`,
          month: new Intl.DateTimeFormat(undefined, { month: "short" }).format(date),
        }
      })
  const counts = new Map(buckets.map((bucket) => [bucket.key, 0]))

  for (const value of dates) {
    const date = new Date(value)
    if (Number.isNaN(date.getTime())) continue
    const key = period === "weekly" ? dateKey(date) : `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, "0")}`
    if (counts.has(key)) counts.set(key, (counts.get(key) ?? 0) + 1)
  }

  return buckets.map((bucket) => ({ month: bucket.month, students: counts.get(bucket.key) ?? 0 }))
}

function monthGrid(month: Date) {
  const firstDay = new Date(month.getFullYear(), month.getMonth(), 1)
  const offset = (firstDay.getDay() + 6) % 7
  const days = new Date(month.getFullYear(), month.getMonth() + 1, 0).getDate()
  return [
    ...Array.from({ length: offset }, () => null),
    ...Array.from({ length: days }, (_, index) => new Date(month.getFullYear(), month.getMonth(), index + 1)),
  ]
}

function batchesForDate(batches: Batch[], date: Date) {
  const key = dateKey(date)
  const today = dateKey(new Date())
  return batches.filter((batch) => {
    if (!batch.classDays?.includes(date.getDay())) return false
    if (batch.startDate && key < batch.startDate.slice(0, 10)) return false
    if (batch.endDate && key > batch.endDate.slice(0, 10)) return false
    if (batch.status === "ACTIVE") return true
    if (batch.status === "COMPLETED") return key <= today
    return false
  })
}

export function AdminDashboardPage() {
  const [paymentStatus, setPaymentStatus] = useState<"pending" | "completed">("pending")
  const [trendPeriod, setTrendPeriod] = useState<EnrollmentPeriod>("monthly")
  const [trendCache, setTrendCache] = useState<Partial<Record<FetchableEnrollmentPeriod, StudentTrendPoint[]>>>({})
  const [trendLoading, setTrendLoading] = useState(false)
  const [trendError, setTrendError] = useState<string | null>(null)
  const [trendRetry, setTrendRetry] = useState(0)
  const [calendarMonth, setCalendarMonth] = useState(() => new Date(new Date().getFullYear(), new Date().getMonth(), 1))
  const [selectedDate, setSelectedDate] = useState(() => new Date())
  const [attendanceByBatch, setAttendanceByBatch] = useState<Record<string, boolean>>({})
  const { data, loading, error, refetch } = useApi<AdminDashboardData>("/admin/dashboard")
  const courseReport = useApi<BatchReport>("/admin/reports/batches")
  const notifications = useApi<AdminNotification[]>("/admin/notifications?limit=50")
  const batchList = useApi<Batch[]>("/admin/batches?limit=100")

  useEffect(() => {
    const refreshTimer = window.setInterval(notifications.refetch, 30_000)
    return () => window.clearInterval(refreshTimer)
  }, [notifications.refetch])

  useEffect(() => {
    if (!batchList.data) return
    let cancelled = false
    setAttendanceByBatch({})
    const dayBatches = batchesForDate(batchList.data, selectedDate).filter((batch) => batch.status === "ACTIVE")
    Promise.all(dayBatches.map(async (batch) => {
      try {
        const response = await api.get<BatchAttendanceStatus>("/admin/attendance", {
          params: { batchId: batch.id, date: dateKey(selectedDate) },
        })
        return [batch.id, response.data.data.marked] as const
      } catch {
        return [batch.id, false] as const
      }
    })).then((results) => {
      if (!cancelled) setAttendanceByBatch(Object.fromEntries(results))
    })
    return () => { cancelled = true }
  }, [batchList.data, selectedDate])

  useEffect(() => {
    if (trendPeriod === "monthly" || trendCache[trendPeriod]) return
    const controller = new AbortController()
    setTrendLoading(true)
    setTrendError(null)
    fetchStudentDates(trendPeriod, controller.signal)
      .then((dates) => setTrendCache((current) => ({ ...current, [trendPeriod]: buildEnrollmentTrend(trendPeriod, dates) })))
      .catch((fetchError: unknown) => {
        if (!controller.signal.aborted) setTrendError(getErrorMessage(fetchError, "Enrollment trend could not be loaded."))
      })
      .finally(() => {
        if (!controller.signal.aborted) setTrendLoading(false)
      })
    return () => controller.abort()
  }, [trendPeriod, trendRetry, trendCache])

  const courseSlices = useMemo<CourseSlice[]>(() => {
    const byCourse = new Map<string, number>()
    for (const row of courseReport.data?.rows ?? []) {
      if (row.students > 0) {
        byCourse.set(row.course, (byCourse.get(row.course) ?? 0) + row.students)
      }
    }

    const ranked = [...byCourse.entries()]
      .map(([name, students]) => ({ name, students }))
      .sort((a, b) => b.students - a.students)

    if (ranked.length <= 5) return ranked
    const top = ranked.slice(0, 5)
    top.push({
      name: "Other courses",
      students: ranked.slice(5).reduce((sum, item) => sum + item.students, 0),
    })
    return top
  }, [courseReport.data])

  if (loading) return <PageLoader />
  if (error || !data) {
    return (
      <div className="space-y-6">
        <PageHeader title="Dashboard" description="Overview of students, mentors, courses, and fees." />
        <ErrorState message={error ?? "Dashboard could not be loaded."} onRetry={refetch} />
      </div>
    )
  }

  const { stats } = data
  const pendingStudents = stats.unpaidStudents + stats.partialStudents
  const totalCourseEnrollments = courseSlices.reduce((sum, item) => sum + item.students, 0)
  const selectedPaymentCount = paymentStatus === "pending" ? pendingStudents : stats.paidStudents
  const paymentProgress = stats.totalStudents > 0 ? Math.min(100, (selectedPaymentCount / stats.totalStudents) * 100) : 0
  const enrollmentTrend = trendPeriod === "monthly" ? data.charts.studentChart : trendCache[trendPeriod] ?? []
  const trendDescription = {
    weekly: "New students · last 7 days",
    monthly: "New students · last 6 months",
    yearly: "New students · last 12 months",
  }[trendPeriod]
  const calendarDays = monthGrid(calendarMonth)
  const selectedBatches = batchesForDate(batchList.data ?? [], selectedDate)
  const featuredCourseNotifications = notifications.data?.filter(
    (notification) => notification.title === "Student interested in a course"
  ) ?? []

  return (
    <div className="animate-page space-y-6 pb-4">
      <PageHeader
        title="Dashboard"
        description="Overview of students, mentors, courses, and fees."
      />

      <div className="stagger grid grid-cols-2 gap-3 lg:grid-cols-4">
        <StatCard
          title="Total Students"
          value={stats.totalStudents}
          icon={Users}
          tone="neutral"
          hint="Currently enrolled"
          to="/admin/students"
          compact
        />
        <StatCard
          title="Total Mentors"
          value={stats.totalMentors}
          icon={UserCheck}
          tone="neutral"
          hint="Teaching staff"
          to="/admin/mentors"
          compact
        />
        <StatCard
          title="Batches"
          value={stats.totalBatches}
          icon={UsersRound}
          tone="neutral"
          hint="Active cohorts"
          to="/admin/batches"
          compact
        />
        <StatCard
          title="Courses"
          value={stats.totalCourses}
          icon={Library}
          tone="neutral"
          hint="Available courses"
          to="/admin/courses"
          compact
        />
      </div>

      <div className="grid items-stretch gap-4 xl:grid-cols-12">
        <div className="flex min-w-0 flex-col gap-4 xl:col-span-7">
          <div className="grid items-stretch gap-4 md:grid-cols-2">
            <div className="grid auto-rows-fr gap-4">
              <Card className="justify-center">
                <CardHeader className="pb-1"><CardTitle>Fees collected</CardTitle></CardHeader>
                <CardContent>
                  <p className="text-3xl font-bold tracking-tight tabular-nums">{formatRupees(stats.totalCollected)}</p>
                </CardContent>
              </Card>
              <Card className="justify-center">
                <CardHeader className="pb-1"><CardTitle>Fees outstanding</CardTitle></CardHeader>
                <CardContent>
                  <p className="text-3xl font-bold tracking-tight tabular-nums text-primary">{formatRupees(stats.totalOutstanding)}</p>
                </CardContent>
              </Card>
            </div>

            <Card className="h-full justify-center">
              <CardHeader className="flex-row flex-wrap items-center justify-between gap-6">
                <div className="flex items-center gap-3">
                  <span className="flex size-10 items-center justify-center rounded-xl bg-primary/10 text-primary">
                    <Wallet className="size-5" />
                  </span>
                  <div>
                    <CardTitle>Payment status</CardTitle>
                  </div>
                </div>
                <div className="inline-flex rounded-full bg-muted p-1" role="group" aria-label="Student payment status filter">
                  {(["pending", "completed"] as const).map((status) => (
                    <button
                      key={status}
                      type="button"
                      aria-pressed={paymentStatus === status}
                      onClick={() => setPaymentStatus(status)}
                      className={`rounded-full px-3 py-1.5 text-xs font-semibold capitalize transition-colors ${paymentStatus === status ? "bg-card text-primary shadow-sm" : "text-muted-foreground hover:text-foreground"}`}
                    >
                      {status}
                    </button>
                  ))}
                </div>
              </CardHeader>
              <CardContent className="space-y-4">
                <div className="flex items-end justify-between gap-3">
                  <div>
                    <p className="text-sm text-muted-foreground">{paymentStatus === "pending" ? "Due students" : "Paid students"}</p>
                    <p className={`mt-1 text-3xl font-bold leading-none tracking-tight tabular-nums ${paymentStatus === "completed" ? "text-positive" : "text-foreground"}`}>{selectedPaymentCount}</p>
                  </div>
                  <span className="rounded-full bg-muted px-3 py-1 text-xs font-semibold text-muted-foreground">
                    {Math.round(paymentProgress)}%
                  </span>
                </div>
                <div className="h-3 overflow-hidden rounded-full bg-muted" role="img" aria-label={`${selectedPaymentCount} ${paymentStatus} students, ${Math.round(paymentProgress)} percent`}>
                  <div className={`h-full rounded-full transition-[width] duration-300 ${paymentStatus === "completed" ? "bg-positive" : "bg-primary"}`} style={{ width: `${paymentProgress}%` }} />
                </div>
              </CardContent>
            </Card>
          </div>

          <Card>
            <CardHeader className="flex-row flex-wrap items-center justify-between gap-3">
              <div className="flex items-center gap-3">
                <span className="flex size-10 items-center justify-center rounded-xl bg-primary/10 text-primary">
                  <TrendingUp className="size-5" />
                </span>
                <div>
                  <CardTitle>Enrollment trend</CardTitle>
                  <p className="mt-1 text-sm text-muted-foreground">{trendDescription}</p>
                </div>
              </div>
              <div className="flex items-center gap-2" role="group" aria-label="Enrollment trend period">
                {(["weekly", "monthly", "yearly"] as const).map((period) => (
                  <button
                    key={period}
                    type="button"
                    aria-pressed={trendPeriod === period}
                    onClick={() => setTrendPeriod(period)}
                    className={`rounded-full px-3 py-1.5 text-xs font-semibold capitalize transition-colors ${trendPeriod === period ? "bg-primary text-primary-foreground shadow-sm" : "border border-border bg-card text-muted-foreground hover:border-primary/30 hover:text-foreground"}`}
                  >
                    {period}
                  </button>
                ))}
              </div>
            </CardHeader>
            <CardContent className="pt-2">
              {trendLoading ? (
                <div className="flex h-56 items-center justify-center text-sm text-muted-foreground">Loading enrollment data…</div>
              ) : trendError ? (
                <div className="flex h-56 flex-col items-center justify-center gap-2 text-center">
                  <p className="text-sm text-muted-foreground">{trendError}</p>
                  <Button variant="outline" size="sm" onClick={() => setTrendRetry((value) => value + 1)}>Try again</Button>
                </div>
              ) : enrollmentTrend.length === 0 ? (
                <div className="flex h-56 items-center justify-center text-sm text-muted-foreground">No enrollment history yet.</div>
              ) : (
                <div className="h-64 w-full" role="img" aria-label={`Line chart of new student registrations for the ${trendPeriod} period`}>
                  <ResponsiveContainer width="100%" height="100%">
                    <AreaChart data={enrollmentTrend} margin={{ top: 12, right: 8, bottom: 0, left: -18 }}>
                      <defs>
                        <linearGradient id="studentEnrollmentFill" x1="0" y1="0" x2="0" y2="1">
                          <stop offset="0%" stopColor="var(--ef-signal)" stopOpacity={0.25} />
                          <stop offset="95%" stopColor="var(--ef-signal)" stopOpacity={0.02} />
                        </linearGradient>
                      </defs>
                      <CartesianGrid vertical={false} stroke="var(--ef-rule)" strokeDasharray="4 4" />
                      <XAxis dataKey="month" axisLine={false} tickLine={false} tick={{ fill: "var(--ef-muted)", fontSize: 12 }} dy={8} />
                      <YAxis allowDecimals={false} axisLine={false} tickLine={false} tick={{ fill: "var(--ef-muted)", fontSize: 12 }} />
                      <Tooltip
                        cursor={{ stroke: "var(--ef-rule-2)", strokeDasharray: "4 4" }}
                        contentStyle={{ borderRadius: 12, borderColor: "var(--ef-rule)", background: "var(--ef-paper-2)" }}
                        formatter={(value) => [Number(value ?? 0).toLocaleString(), "New students"]}
                      />
                      <Area
                        type="monotone"
                        dataKey="students"
                        name="New students"
                        stroke="var(--ef-signal)"
                        strokeWidth={3}
                        fill="url(#studentEnrollmentFill)"
                        activeDot={{ r: 6, strokeWidth: 2, stroke: "var(--ef-signal-ink)" }}
                        dot={{ r: 4, strokeWidth: 2, fill: "var(--ef-paper-2)" }}
                      />
                    </AreaChart>
                  </ResponsiveContainer>
                </div>
              )}
            </CardContent>
          </Card>
          <DashboardNotifications
            notifications={featuredCourseNotifications}
            loading={notifications.loading}
            error={notifications.error}
            onRetry={notifications.refetch}
          />
        </div>

        <div className="flex min-w-0 flex-col gap-4 xl:col-span-5">
            <Card className="h-fit self-start py-2">
              <CardContent className="grid grid-cols-4 gap-2 p-2">
              {QUICK_ACTIONS.map((action) => (
                <Link
                  key={action.to}
                  to={action.to}
                  className="group flex min-h-20 min-w-0 flex-col items-center justify-center gap-1.5 rounded-2xl px-1 py-2 text-center transition-colors hover:bg-muted/70 active:scale-[0.98]"
                >
                  <span className={`flex size-10 shrink-0 items-center justify-center rounded-2xl ${action.tone}`}>
                    <action.icon className="size-[18px]" />
                  </span>
                  <span className="line-clamp-2 text-[11px] font-semibold leading-tight sm:text-xs">{action.label}</span>
                </Link>
              ))}
              </CardContent>
            </Card>

          <Card className="h-fit self-start">
            <CardHeader className="gap-1">
              <div>
                  <CardTitle>Students by course</CardTitle>
                  <p className="mt-1 text-sm text-muted-foreground">Current enrollment across courses</p>
              </div>
            </CardHeader>
            <CardContent>
              {courseReport.loading ? (
                <div className="flex h-52 items-center justify-center text-sm text-muted-foreground">Loading course data…</div>
              ) : courseReport.error ? (
                <div className="flex h-52 flex-col items-center justify-center gap-2 text-center">
                  <p className="text-sm text-muted-foreground">Could not load course data.</p>
                  <Button variant="outline" size="sm" onClick={courseReport.refetch}>Try again</Button>
                </div>
              ) : courseSlices.length === 0 ? (
                <div className="flex h-52 items-center justify-center text-sm text-muted-foreground">No course enrollments yet.</div>
              ) : (
                <div className="grid items-center gap-3 sm:grid-cols-[minmax(130px,0.9fr)_minmax(0,1.1fr)]">
                  <div className="mx-auto w-full max-w-[220px]">
                    <div className="relative h-48 w-full" role="img" aria-label={`Donut chart showing enrollment percentages across ${courseSlices.length} courses`}>
                      <ResponsiveContainer width="100%" height="100%">
                        <PieChart>
                          <Pie data={courseSlices} dataKey="students" nameKey="name" innerRadius="62%" outerRadius="88%" paddingAngle={2} stroke="var(--ef-paper-2)" strokeWidth={2}>
                            {courseSlices.map((slice, index) => (
                              <Cell key={slice.name} fill={COURSE_COLORS[index % COURSE_COLORS.length]} />
                            ))}
                          </Pie>
                          <Tooltip
                            contentStyle={{ borderRadius: 12, borderColor: "var(--ef-rule)", background: "var(--ef-paper-2)" }}
                            formatter={(value, name) => {
                              const count = Number(value ?? 0)
                              const percent = totalCourseEnrollments > 0 ? Math.round((count / totalCourseEnrollments) * 100) : 0
                              return [`${percent}%`, String(name)]
                            }}
                          />
                        </PieChart>
                      </ResponsiveContainer>
                    </div>
                    <p className="mt-1 text-center text-xs text-muted-foreground">
                      <span className="font-semibold tabular-nums text-foreground">{totalCourseEnrollments.toLocaleString()}</span> total enrollments
                    </p>
                  </div>
                  <ul className="grid gap-2" aria-label="Enrollment counts by course">
                    {courseSlices.map((slice, index) => {
                      const shortName = slice.name.replace(/\s*\([^)]*\)\s*$/, "").trim()
                      return (
                        <li key={slice.name} className="flex min-w-0 items-center gap-2 text-sm">
                          <span className="size-2.5 shrink-0 rounded-full" style={{ backgroundColor: COURSE_COLORS[index % COURSE_COLORS.length] }} />
                          <span className="min-w-0 truncate" title={slice.name}>{shortName}</span>
                        </li>
                      )
                    })}
                  </ul>
                </div>
              )}
            </CardContent>
          </Card>

          <Card className="h-fit">
            <CardHeader className="gap-4 pb-3">
              <div>
                <CardTitle>Batch calendar</CardTitle>
                <p className="mt-1 text-sm text-muted-foreground">Select a date to view batches</p>
              </div>
              <div className="-mx-6 grid grid-cols-[1fr_auto_1fr] items-center px-[35px]">
                <Button variant="ghost" size="icon" aria-label="Previous month" className="justify-self-start rounded-full bg-muted/70" onClick={() => {
                  const month = new Date(calendarMonth.getFullYear(), calendarMonth.getMonth() - 1, 1)
                  setCalendarMonth(month)
                  setSelectedDate(month)
                }}>
                  <ChevronLeft className="size-4" />
                </Button>
                <p className="text-center text-sm font-semibold">
                  {calendarMonth.toLocaleDateString(undefined, { month: "long", year: "numeric" })}
                </p>
                <Button variant="ghost" size="icon" aria-label="Next month" className="justify-self-end rounded-full bg-muted/70" onClick={() => {
                  const month = new Date(calendarMonth.getFullYear(), calendarMonth.getMonth() + 1, 1)
                  setCalendarMonth(month)
                  setSelectedDate(month)
                }}>
                  <ChevronRight className="size-4" />
                </Button>
              </div>
            </CardHeader>
            <CardContent className="space-y-3">
              <div className="grid shrink-0 grid-cols-7 gap-y-1 text-center">
                {["M", "T", "W", "T", "F", "S", "S"].map((day, index) => (
                  <span key={`${day}-${index}`} className="py-1 text-[10px] font-semibold text-muted-foreground">{day}</span>
                ))}
                {calendarDays.map((day, index) => {
                  if (!day) return <span key={`blank-${index}`} />
                  const dayBatches = batchesForDate(batchList.data ?? [], day)
                  const hasCompleted = dayBatches.some((batch) => batch.status === "COMPLETED" || (dateKey(day) === dateKey(selectedDate) && attendanceByBatch[batch.id]))
                  const isSelected = dateKey(day) === dateKey(selectedDate)
                  const isToday = dateKey(day) === dateKey(new Date())
                  return (
                    <button
                      key={dateKey(day)}
                      type="button"
                      aria-pressed={isSelected}
                      aria-label={`${day.toLocaleDateString(undefined, { weekday: "long", month: "long", day: "numeric" })}${dayBatches.length ? `, ${dayBatches.length} batch${dayBatches.length === 1 ? "" : "es"}` : ""}`}
                      onClick={() => setSelectedDate(day)}
                      className={`relative mx-auto flex size-8 items-center justify-center rounded-full text-xs transition-colors ${isSelected ? "bg-primary text-primary-foreground" : isToday ? "border border-primary/40 text-primary" : "hover:bg-muted"}`}
                    >
                      {day.getDate()}
                      {dayBatches.length > 0 && (
                        <span className={`absolute -bottom-0.5 size-1.5 rounded-full ${isSelected ? "bg-primary-foreground" : hasCompleted ? "bg-positive" : "bg-primary"}`} />
                      )}
                    </button>
                  )
                })}
              </div>
              <div className="flex shrink-0 flex-wrap items-center gap-x-4 gap-y-1 border-t border-border/70 pt-3 text-[11px] text-muted-foreground">
                <span className="inline-flex items-center gap-1"><CalendarDays className="size-3.5 text-primary" /> Scheduled</span>
                <span className="inline-flex items-center gap-1"><CircleCheck className="size-3.5 text-positive" /> Completed</span>
              </div>
              <div className="flex flex-col space-y-2 border-t border-border/70 pt-3">
                <p className="shrink-0 text-sm font-semibold">{selectedDate.toLocaleDateString(undefined, { weekday: "long", month: "short", day: "numeric" })}</p>
                {batchList.loading ? (
                  <p className="text-xs text-muted-foreground">Loading schedule…</p>
                ) : batchList.error ? (
                  <div className="flex items-center justify-between gap-2">
                    <p className="text-xs text-muted-foreground">Could not load schedule.</p>
                    <Button variant="outline" size="sm" onClick={batchList.refetch}>Retry</Button>
                  </div>
                ) : selectedBatches.length === 0 ? (
                  <p className="text-xs text-muted-foreground">No batches for this date.</p>
                ) : (
                  <ul className="max-h-32 space-y-2 overflow-y-auto overscroll-contain">
                    {selectedBatches.map((batch) => {
                      const completed = batch.status === "COMPLETED" || Boolean(attendanceByBatch[batch.id])
                      return (
                        <li key={batch.id}>
                          <Link to="/admin/batches" className="flex items-center gap-2 rounded-lg bg-muted/50 px-2.5 py-2 transition-colors hover:bg-muted">
                            {completed ? <CircleCheck className="size-4 shrink-0 text-positive" /> : <CalendarDays className="size-4 shrink-0 text-primary" />}
                            <span className="min-w-0 flex-1 truncate text-xs font-medium">{batch.name}</span>
                            <span className="inline-flex shrink-0 items-center gap-1 text-[10px] text-muted-foreground">
                              {!completed && <Clock3 className="size-3" />}{completed ? "Completed" : batch.classTime || "Scheduled"}
                            </span>
                          </Link>
                        </li>
                      )
                    })}
                  </ul>
                )}
              </div>
            </CardContent>
          </Card>
        </div>

      </div>

    </div>
  )
}

function DashboardNotifications({
  notifications,
  loading,
  error,
  onRetry,
}: {
  notifications: AdminNotification[]
  loading: boolean
  error: string | null
  onRetry: () => void
}) {
  return (
    <Card id="notifications" className="h-fit">
      <CardHeader className="flex-row items-center justify-between gap-3">
        <div className="flex items-center gap-3">
          <span className="flex size-9 items-center justify-center rounded-xl bg-primary/10 text-primary">
            <Bell className="size-4.5" />
          </span>
          <div>
            <CardTitle>Course interest</CardTitle>
            <p className="mt-1 text-sm text-muted-foreground">Students interested in featured courses</p>
          </div>
        </div>
      </CardHeader>
      <CardContent>
        {loading && notifications.length === 0 ? (
          <p className="py-4 text-sm text-muted-foreground">Loading notifications…</p>
        ) : error ? (
          <div className="flex items-center justify-between gap-3 py-3">
            <p className="text-sm text-muted-foreground">Could not load notifications.</p>
            <Button variant="outline" size="sm" onClick={onRetry}>Retry</Button>
          </div>
        ) : notifications.length === 0 ? (
          <p className="py-4 text-sm text-muted-foreground">No course interest yet.</p>
        ) : (
          <ul className="max-h-48 divide-y divide-border/70 overflow-y-auto overscroll-contain">
            {notifications.map((notification) => (
                <li key={notification.id} className="flex items-start gap-3 py-3 first:pt-0 last:pb-0">
                  <span className="mt-0.5 flex size-7 shrink-0 items-center justify-center rounded-lg bg-primary/10 text-primary">
                    <BookOpen className="size-3.5" />
                  </span>
                  <div className="min-w-0 flex-1">
                    <div className="flex items-center gap-2">
                      {!notification.isRead && <span className="size-1.5 shrink-0 rounded-full bg-primary" />}
                      <p className="truncate text-sm font-semibold">Course interest</p>
                    </div>
                    <p className="mt-0.5 line-clamp-2 text-xs text-muted-foreground">{notification.body}</p>
                  </div>
                  <time className="shrink-0 pt-0.5 text-[10px] text-muted-foreground" dateTime={notification.createdAt}>
                    {timeAgo(notification.createdAt)}
                  </time>
                </li>
            ))}
          </ul>
        )}
      </CardContent>
    </Card>
  )
}
