import type { LucideIcon } from "lucide-react"
import { TrendingDown, TrendingUp } from "lucide-react"
import { Link } from "react-router-dom"
import { Card, CardContent } from "@/components/ui/card"
import { cn } from "@/lib/utils"

type StatTone = "primary" | "success" | "warning" | "danger" | "info" | "neutral"

const TONE_STYLES: Record<StatTone, string> = {
  primary: "bg-primary/10 text-primary",
  success: "bg-positive-soft text-positive dark:text-positive",
  warning: "bg-caution-soft text-caution dark:text-caution",
  danger: "bg-negative-soft text-negative dark:text-negative",
  info: "bg-info-soft text-info dark:text-info",
  neutral: "bg-muted text-muted-foreground",
}

interface StatCardProps {
  title: string
  value: string | number
  icon: LucideIcon
  /** Small muted caption below the value */
  hint?: string
  /** Trending pill text, e.g. "+12.4%" */
  trend?: string
  trendDirection?: "up" | "down"
  tone?: StatTone
  compact?: boolean
  className?: string
  to?: string
}

export function StatCard({
  title,
  value,
  icon: Icon,
  hint,
  trend,
  trendDirection = "up",
  tone = "primary",
  compact = false,
  className,
  to,
}: StatCardProps) {
  const content = (
    <CardContent className={compact ? "p-3 sm:p-4" : "p-5"}>
      <div className="flex items-start justify-between gap-3">
        <p className="label-micro text-muted-foreground">{title}</p>
        <Icon className={cn(compact ? "size-8 shrink-0 rounded-md p-1.5" : "size-9 shrink-0 rounded-md p-2", TONE_STYLES[tone])} />
      </div>
      <p className={cn("stat-value text-foreground", compact ? "mt-1 text-xl" : "mt-3")}>{value}</p>
      <div className={compact ? "mt-1" : "mt-2.5"}>
        {trend ? (
          <span
            className={cn(
              "inline-flex items-center gap-1 rounded-full px-2 py-0.5 text-xs font-bold ",
              trendDirection === "down"
                ? "bg-negative-soft text-negative dark:text-negative"
                : "bg-positive-soft text-positive dark:text-positive"
            )}
          >
            {trendDirection === "down" ? (
              <TrendingDown className="size-3" />
            ) : (
              <TrendingUp className="size-3" />
            )}
            {trend}
          </span>
        ) : hint ? (
          <span className="text-xs text-muted-foreground">{hint}</span>
        ) : null}
      </div>
    </CardContent>
  )

  const cardClass = cn(
    "group transition-colors",
    compact && "py-0",
    to && "cursor-pointer  hover:border-primary/40 ",
    className
  )

  if (to) {
    return (
      <Link to={to} className={cn("block", className)}>
        <Card className={cardClass}>{content}</Card>
      </Link>
    )
  }

  return <Card className={cardClass}>{content}</Card>
}
