import { Badge } from "@/components/ui/badge"
import { cn } from "@/lib/utils"
import { capitalize } from "@/lib/format"

/**
 * Status pills per the Berry (CodedThemes) design language:
 * soft-tinted backgrounds with strong matching text.
 */
const STATUS_STYLES: Record<string, string> = {
  // Positive / fulfillment (Berry success: light #b9f6ca / dark #00c853)
  ACTIVE: "bg-positive-soft text-positive dark:bg-positive-soft dark:text-positive",
  PUBLISHED: "bg-positive-soft text-positive dark:bg-positive-soft dark:text-positive",
  PRESENT: "bg-positive-soft text-positive dark:bg-positive-soft dark:text-positive",
  GRADED: "bg-positive-soft text-positive dark:bg-positive-soft dark:text-positive",
  COMPLETED: "bg-positive-soft text-positive dark:bg-positive-soft dark:text-positive",
  APPROVED: "bg-positive-soft text-positive dark:bg-positive-soft dark:text-positive",
  ACCEPTED: "bg-positive-soft text-positive dark:bg-positive-soft dark:text-positive",
  SYNCED: "bg-positive-soft text-positive dark:bg-positive-soft dark:text-positive",
  PAID: "bg-positive-soft text-positive dark:bg-positive-soft dark:text-positive",
  GRANTED: "bg-positive-soft text-positive dark:bg-positive-soft dark:text-positive",
  UNLOCKED: "bg-positive-soft text-positive dark:bg-positive-soft dark:text-positive",

  // In progress (Berry primary: light #e3f2fd / main #2196f3)
  IN_PROGRESS: "bg-info-soft text-info dark:bg-info-soft dark:text-info",
  ONGOING: "bg-info-soft text-info dark:bg-info-soft dark:text-info",
  ENROLLED: "bg-info-soft text-info dark:bg-info-soft dark:text-info",
  SUBMITTED: "bg-info-soft text-info dark:bg-info-soft dark:text-info",
  RECEIVED: "bg-info-soft text-info dark:bg-info-soft dark:text-info",
  PARTIAL: "bg-info-soft text-info dark:bg-info-soft dark:text-info",

  LEAVE: "bg-info-soft text-info dark:bg-info-soft dark:text-info",

  // Attention / outstanding (Berry warning: light #fff8e1 / dark #ffc107)
  PENDING: "bg-caution-soft text-caution dark:bg-caution-soft dark:text-caution",
  DUE: "bg-caution-soft text-caution dark:bg-caution-soft dark:text-caution",
  LATE: "bg-caution-soft text-caution dark:bg-caution-soft dark:text-caution",
  OVERDUE: "bg-caution-soft text-caution dark:bg-caution-soft dark:text-caution",
  SUSPENDED: "bg-caution-soft text-caution dark:bg-caution-soft dark:text-caution",
  ON_HOLD: "bg-caution-soft text-caution dark:bg-caution-soft dark:text-caution",
  FLAGGED: "bg-caution-soft text-caution dark:bg-caution-soft dark:text-caution",
  UNDER_REVIEW: "bg-caution-soft text-caution dark:bg-caution-soft dark:text-caution",
  UNPAID: "bg-caution-soft text-caution dark:bg-caution-soft dark:text-caution",

  // Failure / limit (Berry error: light #ef9a9a / dark #c62828)
  ABSENT: "bg-negative-soft text-negative dark:bg-negative-soft dark:text-negative",
  REJECTED: "bg-negative-soft text-negative dark:bg-negative-soft dark:text-negative",
  DISQUALIFIED: "bg-negative-soft text-negative dark:bg-negative-soft dark:text-negative",
  LOCKED: "bg-negative-soft text-negative dark:bg-negative-soft dark:text-negative",
  DENIED: "bg-negative-soft text-negative dark:bg-negative-soft dark:text-negative",

  // Neutral (Berry grey: 100 #eef2f6 / 600 #4b5565)
  INACTIVE: "bg-neutral-soft text-neutral dark:bg-neutral-soft dark:text-neutral",
  DISCONTINUED: "bg-negative-soft text-negative dark:bg-negative-soft dark:text-negative",
  DRAFT: "bg-neutral-soft text-neutral dark:bg-neutral-soft dark:text-neutral",
  ARCHIVED: "bg-neutral-soft text-neutral dark:bg-neutral-soft dark:text-neutral",
  NOT_STARTED: "bg-neutral-soft text-neutral dark:bg-neutral-soft dark:text-neutral",
  UNASSIGNED: "bg-neutral-soft text-neutral dark:bg-neutral-soft dark:text-neutral",
}

interface StatusBadgeProps {
  status: string
  label?: string
  className?: string
}

export function StatusBadge({ status, label, className }: StatusBadgeProps) {
  return (
    <Badge
      variant="outline"
      className={cn(
        "rounded-full border-transparent px-2 py-1 text-xs font-bold ",
        STATUS_STYLES[status] ?? "bg-muted text-muted-foreground",
        className
      )}
    >
      {label ?? capitalize(status).replace(/_/g, " ")}
    </Badge>
  )
}