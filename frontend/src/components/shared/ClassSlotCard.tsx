import { Clock } from "lucide-react"
import { Badge } from "@/components/ui/badge"
import type { ClassSlot } from "@/lib/types"

interface ClassSlotCardProps {
  label: string
  slot: ClassSlot | null
  empty: string
}

/** Compact, read-only summary of a scheduled class slot. */
export function ClassSlotCard({ label, slot, empty }: ClassSlotCardProps) {
  return (
    <div className="rounded-md border border-border bg-card p-4">
      <p className="label-micro text-muted-foreground">{label}</p>
      {slot ? (
        <div className="mt-2 space-y-2">
          <p className="text-base font-medium">
            {slot.batchName}{" "}
            <span className="text-xs font-normal text-muted-foreground">({slot.batchCode})</span>
          </p>
          <p className="text-sm text-muted-foreground">{slot.courseTitle}</p>
          <div className="flex flex-wrap items-center gap-2">
            <Badge variant="outline">
              <Clock className="mr-1 size-3" />
              {slot.day}, {slot.timeLabel}
            </Badge>
            {slot.mentorName ? <Badge variant="secondary">{slot.mentorName}</Badge> : null}
          </div>
          <p className="text-xs text-muted-foreground">
            {slot.studentCount} student{slot.studentCount === 1 ? "" : "s"} · {slot.status.toLowerCase()}
          </p>
        </div>
      ) : (
        <p className="mt-2 text-sm text-muted-foreground">{empty}</p>
      )}
    </div>
  )
}
