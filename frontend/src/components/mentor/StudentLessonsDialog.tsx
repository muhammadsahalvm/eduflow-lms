import { useEffect, useMemo, useState } from "react"
import { CheckCircle2, Circle } from "lucide-react"
import { toast } from "sonner"
import { api, getErrorMessage } from "@/lib/api"
import { Button } from "@/components/ui/button"
import { Badge } from "@/components/ui/badge"
import { Dialog, DialogContent, DialogHeader, DialogTitle } from "@/components/ui/dialog"
import { cn } from "@/lib/utils"
import type { MentorStudentLesson, MentorStudentLessons } from "@/lib/types"

interface StudentLessonsDialogProps {
  studentId: string | null
  batchId: string | null
  studentName?: string | null
  onClose: () => void
}

/** Mentor-only dialog: mark lesson completion for one student in one assigned batch. */
export function StudentLessonsDialog({
  studentId,
  batchId,
  studentName,
  onClose,
}: StudentLessonsDialogProps) {
  const [data, setData] = useState<MentorStudentLessons | null>(null)
  const [loading, setLoading] = useState(false)
  const [savingId, setSavingId] = useState<string | null>(null)
  const open = Boolean(studentId && batchId)

  useEffect(() => {
    if (!studentId || !batchId) {
      setData(null)
      return
    }
    let cancelled = false
    setData(null)
    setLoading(true)
    api
      .get(`/mentor/batches/${batchId}/students/${studentId}/lessons`)
      .then(({ data: res }) => {
        if (!cancelled) setData(res.data as MentorStudentLessons)
      })
      .catch((err) => {
        if (!cancelled) toast.error(getErrorMessage(err))
      })
      .finally(() => {
        if (!cancelled) setLoading(false)
      })
    return () => {
      cancelled = true
    }
  }, [studentId, batchId])

  const groupedLessons = useMemo(() => {
    const groups = new Map<string, MentorStudentLesson[]>()
    data?.lessons.forEach((lesson) => {
      const key = lesson.moduleTitle || "Lessons"
      const group = groups.get(key) ?? []
      group.push(lesson)
      groups.set(key, group)
    })
    return Array.from(groups.entries())
  }, [data])

  const toggleLesson = async (lesson: MentorStudentLesson) => {
    if (!studentId || !batchId) return
    const completed = !lesson.completed
    setSavingId(lesson.id)
    try {
      await api.post(
        `/mentor/batches/${batchId}/students/${studentId}/lessons/${lesson.id}/progress`,
        { completed, progressPercent: completed ? 100 : 0 }
      )
      setData((prev) =>
        prev
          ? {
              ...prev,
              lessons: prev.lessons.map((item) =>
                item.id === lesson.id
                  ? {
                      ...item,
                      completed,
                      progressPercent: completed ? 100 : 0,
                      completedAt: completed ? new Date().toISOString() : null,
                      markedByMentor: true,
                    }
                  : item
              ),
            }
          : prev
      )
      toast.success(completed ? "Lesson marked complete" : "Lesson reopened")
    } catch (err) {
      toast.error(getErrorMessage(err))
    } finally {
      setSavingId(null)
    }
  }

  const completedCount = data?.lessons.filter((lesson) => lesson.completed).length ?? 0
  const totalCount = data?.lessons.length ?? 0

  return (
    <Dialog open={open} onOpenChange={(nextOpen) => { if (!nextOpen) onClose() }}>
      <DialogContent className="max-h-[90vh] overflow-y-auto sm:max-w-2xl">
        <DialogHeader>
          <DialogTitle>Lesson progress · {studentName ?? data?.student.name ?? "Student"}</DialogTitle>
        </DialogHeader>

        {loading && !data ? (
          <p className="py-8 text-center text-sm text-muted-foreground">Loading lessons…</p>
        ) : data ? (
          <div className="space-y-5">
            <div className="flex flex-wrap items-center justify-between gap-2 rounded-md border border-border bg-card p-3">
              <div className="min-w-0">
                <p className="truncate text-sm font-medium">
                  {data.batch.name} <span className="text-xs text-muted-foreground">({data.batch.code})</span>
                </p>
                <p className="truncate text-xs text-muted-foreground">
                  {data.student.admissionNumber} · {data.student.email}
                </p>
              </div>
              <Badge variant="outline">
                {completedCount}/{totalCount} lessons completed
              </Badge>
            </div>

            {totalCount === 0 ? (
              <p className="py-8 text-center text-sm text-muted-foreground">
                No lessons in this batch course yet.
              </p>
            ) : (
              <div className="space-y-4">
                {groupedLessons.map(([moduleTitle, lessons]) => (
                  <div key={moduleTitle}>
                    <p className="mb-2 text-sm font-semibold">{moduleTitle}</p>
                    <ul className="space-y-2">
                      {lessons.map((lesson) => (
                        <li
                          key={lesson.id}
                          className={cn(
                            "flex items-center justify-between gap-3 rounded-md border border-border bg-card p-3",
                            lesson.completed && "border-positive bg-positive-soft"
                          )}
                        >
                          <div className="flex min-w-0 items-start gap-3">
                            {lesson.completed ? (
                              <CheckCircle2 className="mt-0.5 size-4 shrink-0 text-positive" />
                            ) : (
                              <Circle className="mt-0.5 size-4 shrink-0 text-muted-foreground" />
                            )}
                            <div className="min-w-0 space-y-0.5">
                              <p className="truncate text-sm font-medium">{lesson.title}</p>
                              <p className="text-xs text-muted-foreground">
                                {lesson.completed
                                  ? `Completed · ${lesson.markedByMentor ? "marked by you" : "marked by another mentor"}`
                                  : "Not completed yet"}
                              </p>
                            </div>
                          </div>
                          <Button
                            variant="outline"
                            size="sm"
                            className="shrink-0"
                            disabled={savingId === lesson.id}
                            onClick={() => void toggleLesson(lesson)}
                          >
                            {savingId === lesson.id
                              ? "Saving…"
                              : lesson.completed
                                ? "Reopen"
                                : "Mark complete"}
                          </Button>
                        </li>
                      ))}
                    </ul>
                  </div>
                ))}
              </div>
            )}
          </div>
        ) : null}
      </DialogContent>
    </Dialog>
  )
}
