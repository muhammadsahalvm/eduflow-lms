import { useState } from "react"
import { BadgeCheck, Banknote, Clock3, Info } from "lucide-react"
import { useApi } from "@/hooks/useApi"
import { useListData } from "@/hooks/useListData"
import { PageHeader } from "@/components/shared/PageHeader"
import { StatCard } from "@/components/shared/StatCard"
import { DataTable, type Column } from "@/components/shared/DataTable"
import { Pagination } from "@/components/shared/Pagination"
import { StatusBadge } from "@/components/shared/StatusBadge"
import { ErrorState } from "@/components/shared/ErrorState"
import { formatDate, formatMoney } from "@/lib/format"
import type { FeePayment, FeeSummary } from "@/lib/types"

const PAGE_SIZE = 10

export function StudentFeesPage() {
  const [page, setPage] = useState(1)
  const fee = useApi<FeeSummary>("/student/fees")
  const payments = useListData<FeePayment>(`/student/fees/payments?page=${page}&limit=${PAGE_SIZE}`)

  const columns: Column<FeePayment>[] = [
    {
      key: "date",
      header: "Date",
      cell: (row) => formatDate(row.paidAt),
    },
    {
      key: "amount",
      header: "Amount",
      cell: (row) => <span className="font-medium">{formatMoney(row.amount)}</span>,
    },
    {
      key: "method",
      header: "Method",
      cell: (row) => row.method.replace("_", " "),
    },
    {
      key: "reference",
      header: "Reference",
      cell: (row) => row.reference ?? "—",
    },
    {
      key: "note",
      header: "Note",
      cell: (row) => row.note ?? "—",
    },
  ]

  return (
    <div className="space-y-6">
      <PageHeader title="My Fees" description="Your fee balance and payment history." />

      {fee.error ? <ErrorState message={fee.error} onRetry={fee.refetch} /> : null}
      <div className="grid gap-4 sm:grid-cols-3">
        <StatCard
          title="Total fee"
          value={formatMoney(fee.data?.totalFee)}
          icon={Banknote}
          tone="primary"
        />
        <StatCard
          title="Total paid"
          value={formatMoney(fee.data?.totalPaid)}
          icon={BadgeCheck}
          tone="success"
          hint={`${fee.data?.paymentCount ?? 0} payments`}
        />
        <StatCard
          title="Remaining"
          value={formatMoney(fee.data?.remaining)}
          icon={Clock3}
          tone={fee.data?.remaining ? "warning" : "success"}
          hint={fee.data?.status ? `Status: ${fee.data.status.toLowerCase()}` : undefined}
        />
      </div>

      <div className="flex items-start gap-3 rounded-md border border-border bg-card p-4 text-sm">
        <Info className="mt-0.5 size-4 shrink-0 text-muted-foreground" />
        <div className="space-y-1">
          <p className="font-medium">Course content access</p>
          <p className="text-muted-foreground">
            Module titles stay visible. Lessons, videos and attachments unlock automatically when
            your balance reaches zero. Your administrator can also grant or lock specific modules
            for your account.
          </p>
          {fee.data ? <StatusBadge status={fee.data.status} /> : null}
        </div>
      </div>

      <div>
        <h2 className="mb-3 text-lg font-semibold">Payment history</h2>
        {payments.error ? <ErrorState message={payments.error} onRetry={payments.refetch} /> : null}
        <DataTable
          columns={columns}
          data={payments.data}
          loading={payments.loading}
          keyExtractor={(row) => row.id}
          emptyMessage="No payments have been recorded yet."
        />
        <Pagination meta={payments.meta} onPageChange={setPage} />
      </div>
    </div>
  )
}
