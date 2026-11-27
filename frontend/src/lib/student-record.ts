import type { Student } from "@/lib/types"

export function attendanceProgress(student: Student): number {
  if (student.attendanceCount === 0) return 0
  const present = student.attendanceSummary.PRESENT ?? 0
  const late = student.attendanceSummary.LATE ?? 0
  return Math.round(((present + late) / student.attendanceCount) * 100)
}

export function nextAction(student: Student): string {
  if (student.user.status !== "ACTIVE") return "Activate account"
  if (!student.batch) return "Assign batch"
  return "Review record"
}
