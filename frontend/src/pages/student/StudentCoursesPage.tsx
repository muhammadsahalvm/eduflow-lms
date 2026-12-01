import { useEffect, useState } from "react"
import { BookOpen, CheckCircle2, Circle, ExternalLink, Lock, PlayCircle } from "lucide-react"
import { api, getErrorMessage } from "@/lib/api"
import { PageHeader } from "@/components/shared/PageHeader"
import { PageLoader } from "@/components/shared/PageLoader"
import { ErrorState } from "@/components/shared/ErrorState"
import { EmptyState } from "@/components/shared/EmptyState"
import { StatusBadge } from "@/components/shared/StatusBadge"
import { Button } from "@/components/ui/button"
import { Badge } from "@/components/ui/badge"
import { Card, CardContent } from "@/components/ui/card"
import { Dialog, DialogContent, DialogHeader, DialogTitle } from "@/components/ui/dialog"
import { cn } from "@/lib/utils"
import type { ModuleAccessDecision } from "@/lib/types"

interface StudentLesson {
  id: string
  title: string
  description: string | null
  videoUrl: string | null
  videoProvider: string | null
  attachmentUrl: string | null
  attachmentName: string | null
  contentType: string | null
  duration: number
  completed: boolean
  progressPercent: number
  locked: boolean
}

interface StudentModule {
  id: string
  title: string
  description: string | null
  order: number
  access: ModuleAccessDecision
  lessons: StudentLesson[]
}

interface StudentCourse {
  id: string
  title: string
  code: string
  description: string | null
  color: string | null
  totalLessons: number
  completedLessons: number
  modules: StudentModule[]
}

export function StudentCoursesPage() {
  const [courses, setCourses] = useState<StudentCourse[] | null>(null)
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)
  const [detail, setDetail] = useState<StudentCourse | null>(null)

  const load = async () => {
    setLoading(true)
    setError(null)
    try {
      const { data } = await api.get("/student/courses")
      setCourses(data.data as StudentCourse[])
    } catch (err) {
      setError(getErrorMessage(err))
    } finally {
      setLoading(false)
    }
  }

  useEffect(() => {
    void load()
  }, [])

  if (loading && !courses) return <PageLoader />
  if (error && !courses) {
    return (
      <div className="space-y-6">
        <PageHeader title="My Courses" description="Courses you are enrolled in." />
        <ErrorState message={error} onRetry={load} />
      </div>
    )
  }

  return (
    <div className="space-y-6">
      <PageHeader title="My Courses" description="Courses you are enrolled in." />

      {courses && courses.length === 0 ? (
        <EmptyState
          icon={BookOpen}
          title="No courses yet"
          description="Courses you are enrolled in will appear here."
        />
      ) : (
        <div className="stagger grid gap-4 sm:grid-cols-2 xl:grid-cols-3">
          {courses?.map((course) => {
            const percent =
              course.totalLessons === 0 ? 0 : Math.round((course.completedLessons / course.totalLessons) * 100)
            return (
              <Card key={course.id} className="transition-colors hover:border-primary/40">
                <CardContent className="space-y-4 p-6">
                  <div className="flex items-start justify-between gap-3">
                    <div
                      className="flex size-11 shrink-0 items-center justify-center rounded-lg text-sm font-semibold text-accent-foreground"
                      style={{ background: course.color ?? "var(--color-accent)" }}
                    >
                      {course.code.slice(0, 3).toUpperCase()}
                    </div>
                    <Badge variant="outline">
                      {course.completedLessons}/{course.totalLessons} lessons
                    </Badge>
                  </div>
                  <div className="space-y-1">
                    <p className="truncate font-medium">{course.title}</p>
                    <p className="line-clamp-2 text-xs text-muted-foreground">
                      {course.description ?? "No description."}
                    </p>
                  </div>
                  <div className="space-y-2">
                    <div className="flex items-center justify-between text-xs text-muted-foreground">
                      <span>Progress</span>
                      <span>{percent}%</span>
                    </div>
                    <div className="h-2 overflow-hidden rounded-full bg-muted">
                      <div className="h-full rounded-full bg-primary" style={{ width: `${percent}%` }} />
                    </div>
                  </div>
                  <Button variant="outline" size="sm" className="w-full" onClick={() => setDetail(course)}>
                    View course
                  </Button>
                </CardContent>
              </Card>
            )
          })}
        </div>
      )}

      <CourseDetailDialog course={detail} onClose={() => setDetail(null)} />
    </div>
  )
}

function CourseDetailDialog({ course, onClose }: { course: StudentCourse | null; onClose: () => void }) {
  const [selected, setSelected] = useState<StudentLesson | null>(null)
  const allLessons = course?.modules.flatMap((module) => module.lessons) ?? []

  useEffect(() => {
    setSelected(null)
  }, [course?.id])

  return (
    <Dialog open={Boolean(course)} onOpenChange={(open) => { if (!open) onClose() }}>
      <DialogContent className="max-h-[90vh] overflow-y-auto sm:max-w-3xl">
        <DialogHeader>
          <DialogTitle>{course ? `${course.title} · ${course.code}` : "Course"}</DialogTitle>
        </DialogHeader>
        {course ? (
          <div className="space-y-6">
            <div>
              <p className="text-sm text-muted-foreground">{course.description ?? "No description."}</p>
              <div className="mt-3 flex flex-wrap items-center gap-2">
                <Badge variant="outline">
                  {course.completedLessons}/{course.totalLessons} lessons completed
                </Badge>
                <span className="text-xs text-muted-foreground">
                  Completion is recorded by your mentor.
                </span>
              </div>
            </div>

            {selected && !selected.locked ? (
              <LessonPlayer lesson={selected} onClose={() => setSelected(null)} />
            ) : null}

            {allLessons.length === 0 ? (
              <p className="py-8 text-center text-sm text-muted-foreground">
                No lessons available yet.
              </p>
            ) : (
              <div className="space-y-4">
                {course.modules.map((module) => {
                  const moduleLocked = module.access ? !module.access.allowed : false
                  return (
                    <div key={module.id}>
                      <div className="mb-2 flex flex-wrap items-center gap-2">
                        <p className="text-sm font-semibold">{module.title}</p>
                        {moduleLocked ? (
                          <StatusBadge status="LOCKED" />
                        ) : module.access?.source === "GRANT" ? (
                          <StatusBadge status="UNLOCKED" label="Granted" />
                        ) : null}
                        {moduleLocked && module.access?.reason ? (
                          <span className="text-xs text-muted-foreground">{module.access.reason}</span>
                        ) : null}
                      </div>
                      <ul className="space-y-2">
                        {module.lessons.map((lesson) => {
                          const locked = moduleLocked || lesson.locked
                          const playable = !locked && Boolean(lesson.videoUrl || lesson.attachmentUrl)
                          return (
                            <li key={lesson.id}>
                              <button
                                type="button"
                                disabled={!playable}
                                onClick={() => setSelected(lesson)}
                                className={cn(
                                  "flex w-full items-start justify-between gap-3 rounded-lg border p-3 text-left transition-colors",
                                  playable ? "cursor-pointer hover:border-primary/50 hover:bg-muted/40" : "cursor-default",
                                  lesson.completed && !locked && "border-positive bg-positive-soft"
                                )}
                              >
                                <div className="flex min-w-0 items-start gap-3">
                                  {locked ? (
                                    <Lock className="mt-0.5 size-4 shrink-0 text-muted-foreground" />
                                  ) : lesson.completed ? (
                                    <CheckCircle2 className="mt-0.5 size-4 shrink-0 text-positive dark:text-positive" />
                                  ) : (
                                    <Circle className="mt-0.5 size-4 shrink-0 text-muted-foreground" />
                                  )}
                                  <div className="min-w-0 space-y-0.5">
                                    <p className="truncate text-sm font-medium">{lesson.title}</p>
                                    {lesson.description && !locked ? (
                                      <p className="line-clamp-2 text-xs text-muted-foreground">
                                        {lesson.description}
                                      </p>
                                    ) : null}
                                    <p className="text-xs text-muted-foreground">
                                      {locked
                                        ? "Locked — clear your fees or contact your administrator"
                                        : lesson.completed
                                          ? "Marked complete by your mentor"
                                          : "Not completed yet"}
                                    </p>
                                  </div>
                                </div>
                                <Badge variant="outline" className="shrink-0">
                                  {locked ? "Locked" : `${lesson.progressPercent}%`}
                                </Badge>
                              </button>
                            </li>
                          )
                        })}
                      </ul>
                    </div>
                  )
                })}
              </div>
            )}
          </div>
        ) : null}
      </DialogContent>
    </Dialog>
  )
}

function LessonPlayer({ lesson, onClose }: { lesson: StudentLesson; onClose: () => void }) {
  const provider = lesson.videoProvider ?? "DIRECT"
  const isEmbed = provider === "GOOGLE_DRIVE" || provider === "YOUTUBE"
  const isDirectVideo = /\.(mp4|webm|ogg)(\?|$)/i.test(lesson.videoUrl ?? "")

  return (
    <div className="space-y-3 rounded-lg border bg-muted/30 p-4">
      <div className="flex items-center justify-between gap-3">
        <div className="flex items-center gap-2">
          <PlayCircle className="size-4 text-primary" />
          <p className="text-sm font-medium">{lesson.title}</p>
        </div>
        <Button variant="ghost" size="sm" onClick={onClose}>
          Close
        </Button>
      </div>
      {lesson.videoUrl ? (
        isEmbed ? (
          <iframe
            title={lesson.title}
            src={lesson.videoUrl}
            className="aspect-video w-full rounded-md border-0"
            allow="autoplay; fullscreen; encrypted-media"
            allowFullScreen
            referrerPolicy="strict-origin-when-cross-origin"
          />
        ) : isDirectVideo ? (
          <video controls className="aspect-video w-full rounded-md bg-black" src={lesson.videoUrl} />
        ) : (
          <Button
            variant="outline"
            size="sm"
            onClick={() => window.open(lesson.videoUrl ?? "", "_blank")}
          >
            Open video <ExternalLink className="size-4" />
          </Button>
        )
      ) : null}
      {lesson.attachmentUrl ? (
        <Button
          variant="outline"
          size="sm"
          onClick={() => window.open(lesson.attachmentUrl ?? "", "_blank")}
        >
          {lesson.attachmentName ?? "Download attachment"} <ExternalLink className="size-4" />
        </Button>
      ) : null}
    </div>
  )
}
