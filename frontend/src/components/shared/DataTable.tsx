import type { ReactNode } from "react"
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from "@/components/ui/table"
import { InlineLoader } from "@/components/shared/PageLoader"
import { cn } from "@/lib/utils"

export interface Column<T> {
  key: string
  header: string
  cell?: (row: T) => ReactNode
  className?: string
  headerClassName?: string
}

interface DataTableProps<T> {
  columns: Column<T>[]
  data: T[]
  keyExtractor: (row: T) => string
  loading?: boolean
  emptyMessage?: string
  emptyAction?: ReactNode
  onRowClick?: (row: T) => void
}

export function DataTable<T>({
  columns,
  data,
  keyExtractor,
  loading,
  emptyMessage = "No records found.",
  emptyAction,
  onRowClick,
}: DataTableProps<T>) {
  if (loading) {
    return <InlineLoader />
  }

  if (data.length === 0) {
    return (
      <div className="flex flex-col items-center gap-3 rounded-md border border-dashed bg-card py-12 text-center">
        <p className="text-sm text-muted-foreground">{emptyMessage}</p>
        {emptyAction}
      </div>
    )
  }

  return (
    <div className="overflow-x-auto rounded-md border border-border bg-card shadow-card">
      <Table className="min-w-[560px]">
        <TableHeader>
          <TableRow className="bg-muted/60 hover:bg-muted/60">
            {columns.map((col) => (
              <TableHead
                key={col.key}
                className={cn(
                  "text-xs font-bold text-muted-foreground",
                  col.headerClassName
                )}
              >
                {col.header}
              </TableHead>
            ))}
          </TableRow>
        </TableHeader>
        <TableBody>
          {data.map((row) => (
            <TableRow
              key={keyExtractor(row)}
              className={cn("transition-colors hover:bg-muted/40", onRowClick && "cursor-pointer")}
              onClick={(event) => {
                if (!onRowClick) return
                const target = event.target
                if (target instanceof Element && target.closest("a, button, input, [role=button], [role=menuitem]")) return
                onRowClick(row)
              }}
              onKeyDown={(event) => {
                const target = event.target
                const isInteractive = target instanceof Element && target.closest("a, button, input, [role=button], [role=menuitem]")
                if (onRowClick && !isInteractive && (event.key === "Enter" || event.key === " ")) {
                  event.preventDefault()
                  onRowClick(row)
                }
              }}
              role={onRowClick ? "link" : undefined}
              tabIndex={onRowClick ? 0 : undefined}
              aria-label={onRowClick ? "Open record details" : undefined}
            >
              {columns.map((col) => (
                <TableCell key={col.key} className={col.className}>
                  {col.cell ? col.cell(row) : null}
                </TableCell>
              ))}
            </TableRow>
          ))}
        </TableBody>
      </Table>
    </div>
  )
}
