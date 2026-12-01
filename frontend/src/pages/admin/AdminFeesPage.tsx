import { useEffect, useState } from "react"
import { Banknote, CheckCircle2 as CheckIcon, Clock3, Receipt, Wallet } from "lucide-react"
import { toast } from "sonner"
import { api, getErrorMessage } from "@/lib/api"
import { useApi } from "@/hooks/useApi"
import { useListData } from "@/hooks/useListData"
import { PageHeader } from "@/components/shared/PageHeader"
import { DataTable, type Column } from "@/components/shared/DataTable"
import { Pagination } from "@/components/shared/Pagination"
import { SearchInput } from "@/components/shared/SearchInput"
import { StatusBadge } from "@/components/shared/StatusBadge"
import { StatCard } from "@/components/shared/StatCard"
import { ErrorState } from "@/components/shared/ErrorState"
import { Button } from "@/components/ui/button"
import { Input } from "@/components/ui/input"
import { Label } from "@/components/ui/label"
import { Textarea } from "@/components/ui/textarea"
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from "@/components/ui/select"
import {
  Dialog,
  DialogContent,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from "@/components/ui/dialog"
import { formatDate, formatMoney, fullName } from "@/lib/format"
import type { FeeOverview, FeePayment, FeeStatus, FeeSummary } from "@/lib/types"

const PAGE_SIZE = 10
const METHODS = ["CASH", "UPI", "CARD", "BANK_TRANSFER", "CHEQUE", "OTHER"]

interface FeeRow extends FeeSummary {
  user?: { firstName: string; lastName: string; email: string }
}

export function AdminFeesPage() {
  const [page, setPage] = useState(1)
  const [search, setSearch] = useState("")
  const [debouncedSearch, setDebouncedSearch] = useState("")
  const [status, setStatus] = useState<FeeStatus | "ALL">("ALL")
  const [feeTarget, setFeeTarget] = useState<FeeRow | null>(null)
  const [paymentTarget, setPaymentTarget] = useState<FeeRow | null>(null)
  const [historyTarget, setHistoryTarget] = useState<FeeRow | null>(null)

  useEffect(() => {
    const timer = setTimeout(() => {
      setDebouncedSearch(search)
      setPage(1)
    }, 300)
    return () => clearTimeout(timer)
  }, [search])

  const overview = useApi<FeeOverview>("/admin/fees/overview")
  const query = `/admin/fees?page=${page}&limit=${PAGE_SIZE}${
    debouncedSearch ? `&search=${encodeURIComponent(debouncedSearch)}` : ""
  }${status !== "ALL" ? `&status=${status}` : ""}`
  const fees = useListData<FeeRow>(query)

  const columns: Column<FeeRow>[] = [
    {
      key: "student",
      header: "Student",
      cell: (row) => (
        <div className="space-y-0.5">
          <p className="font-medium">
            {row.user ? fullName(row.user.firstName, row.user.lastName) : row.admissionNumber}
          </p>
          <p className="text-xs text-muted-foreground">{row.admissionNumber}</p>
        </div>
      ),
    },
    { key: "total", header: "Total fee", cell: (row) => formatMoney(row.totalFee) },
    { key: "paid", header: "Paid", cell: (row) => formatMoney(row.totalPaid) },
    {
      key: "remaining",
      header: "Remaining",
      cell: (row) => (
        <span className={row.remaining > 0 ? "font-semibold text-caution" : "text-positive"}>
          {formatMoney(row.remaining)}
        </span>
      ),
    },
    {
      key: "status",
      header: "Status",
      cell: (row) => <StatusBadge status={row.status} />,
    },
    {
      key: "actions",
      header: "Actions",
      cell: (row) => (
        <div className="flex flex-wrap gap-2">
          <Button variant="outline" size="sm" onClick={() => setFeeTarget(row)}>
            Set fee
          </Button>
          <Button size="sm" onClick={() => setPaymentTarget(row)}>
            Record payment
          </Button>
          <Button variant="ghost" size="sm" onClick={() => setHistoryTarget(row)}>
            History
          </Button>
        </div>
      ),
    },
  ]

  return (
    <div className="space-y-6">
      <PageHeader title="Fees" description="Set student fees, record payments and track balances." />

      {overview.error ? <ErrorState message={overview.error} onRetry={overview.refetch} /> : null}
      <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        <StatCard
          title="Total collected"
          value={formatMoney(overview.data?.totalCollected)}
          icon={Wallet}
          tone="success"
          hint="Across all recorded payments"
        />
        <StatCard
          title="Outstanding"
          value={formatMoney(overview.data?.totalOutstanding)}
          icon={Clock3}
          tone="warning"
          hint={`${overview.data?.partialStudents ?? 0} partially paid`}
        />
        <StatCard
          title="Fully paid"
          value={overview.data?.paidStudents ?? 0}
          icon={CheckIcon}
          tone="info"
          hint={`${overview.data?.unpaidStudents ?? 0} unpaid`}
        />
        <StatCard
          title="Agreed fees"
          value={formatMoney(overview.data?.totalFee)}
          icon={Banknote}
          tone="neutral"
          hint="Total student fee setup"
        />
      </div>

      {fees.error ? <ErrorState message={fees.error} onRetry={fees.refetch} /> : null}

      <div className="flex flex-col gap-3 sm:flex-row sm:items-center">
        <div className="sm:max-w-xs">
          <SearchInput value={search} onChange={setSearch} placeholder="Search student or admission no." />
        </div>
        <Select value={status} onValueChange={(value) => { setStatus((value as FeeStatus) ?? "ALL"); setPage(1) }}>
          <SelectTrigger className="sm:w-44">
            <SelectValue placeholder="Fee status" />
          </SelectTrigger>
          <SelectContent>
            <SelectItem value="ALL">All statuses</SelectItem>
            <SelectItem value="PAID">Paid</SelectItem>
            <SelectItem value="PARTIAL">Partial</SelectItem>
            <SelectItem value="UNPAID">Unpaid</SelectItem>
          </SelectContent>
        </Select>
      </div>

      <DataTable
        columns={columns}
        data={fees.data}
        loading={fees.loading}
        keyExtractor={(row) => row.studentId}
        emptyMessage="No students match these filters."
      />
      <Pagination meta={fees.meta} onPageChange={setPage} />

      <SetFeeDialog
        student={feeTarget}
        onClose={() => setFeeTarget(null)}
        onSaved={() => { fees.refetch(); overview.refetch() }}
      />
      <PaymentDialog
        student={paymentTarget}
        onClose={() => setPaymentTarget(null)}
        onSaved={() => { fees.refetch(); overview.refetch() }}
      />
      <PaymentHistoryDialog student={historyTarget} onClose={() => setHistoryTarget(null)} />
    </div>
  )
}

function SetFeeDialog({
  student,
  onClose,
  onSaved,
}: {
  student: FeeRow | null
  onClose: () => void
  onSaved: () => void
}) {
  const [totalFee, setTotalFee] = useState("")
  const [saving, setSaving] = useState(false)

  useEffect(() => {
    if (student) setTotalFee(String(student.totalFee ?? 0))
  }, [student])

  const submit = async () => {
    if (!student) return
    setSaving(true)
    try {
      await api.put(`/admin/students/${student.studentId}/fee`, { totalFee: Number(totalFee) })
      toast.success("Total fee updated.")
      onSaved()
      onClose()
    } catch (err) {
      toast.error(getErrorMessage(err))
    } finally {
      setSaving(false)
    }
  }

  return (
    <Dialog open={Boolean(student)} onOpenChange={(open) => { if (!open) onClose() }}>
      <DialogContent>
        <DialogHeader>
          <DialogTitle>Set total fee</DialogTitle>
        </DialogHeader>
        <div className="space-y-3 py-2">
          <p className="text-sm text-muted-foreground">
            {student?.admissionNumber} · currently {formatMoney(student?.totalFee)}
          </p>
          <div className="space-y-2">
            <Label htmlFor="total-fee">Total fee</Label>
            <Input
              id="total-fee"
              type="number"
              min={0}
              step="0.01"
              value={totalFee}
              onChange={(event) => setTotalFee(event.target.value)}
            />
          </div>
          <p className="text-xs text-muted-foreground">
            Module content unlocks automatically when the remaining balance reaches zero, unless an
            admin has granted or denied that module explicitly.
          </p>
        </div>
        <DialogFooter>
          <Button variant="outline" onClick={onClose}>Cancel</Button>
          <Button onClick={submit} disabled={saving}>{saving ? "Saving…" : "Save"}</Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  )
}

function PaymentDialog({
  student,
  onClose,
  onSaved,
}: {
  student: FeeRow | null
  onClose: () => void
  onSaved: () => void
}) {
  const [amount, setAmount] = useState("")
  const [method, setMethod] = useState("CASH")
  const [reference, setReference] = useState("")
  const [note, setNote] = useState("")
  const [paidAt, setPaidAt] = useState("")
  const [saving, setSaving] = useState(false)

  useEffect(() => {
    setAmount("")
    setMethod("CASH")
    setReference("")
    setNote("")
    setPaidAt("")
  }, [student])

  const submit = async () => {
    if (!student) return
    setSaving(true)
    try {
      await api.post(`/admin/students/${student.studentId}/payments`, {
        amount: Number(amount),
        method,
        reference: reference || undefined,
        note: note || undefined,
        paidAt: paidAt ? new Date(paidAt).toISOString() : undefined,
      })
      toast.success("Payment recorded.")
      onSaved()
      onClose()
    } catch (err) {
      toast.error(getErrorMessage(err))
    } finally {
      setSaving(false)
    }
  }

  return (
    <Dialog open={Boolean(student)} onOpenChange={(open) => { if (!open) onClose() }}>
      <DialogContent>
        <DialogHeader>
          <DialogTitle>Record payment</DialogTitle>
        </DialogHeader>
        <div className="space-y-3 py-2">
          <p className="text-sm text-muted-foreground">
            {student?.admissionNumber} · remaining {formatMoney(student?.remaining)}
          </p>
          <div className="grid gap-3 sm:grid-cols-2">
            <div className="space-y-2">
              <Label htmlFor="payment-amount">Amount</Label>
              <Input
                id="payment-amount"
                type="number"
                min="0.01"
                step="0.01"
                value={amount}
                onChange={(event) => setAmount(event.target.value)}
              />
            </div>
            <div className="space-y-2">
              <Label>Method</Label>
              <Select value={method} onValueChange={(value) => setMethod(value ?? "CASH")}>
                <SelectTrigger>
                  <SelectValue />
                </SelectTrigger>
                <SelectContent>
                  {METHODS.map((item) => (
                    <SelectItem key={item} value={item}>
                      {item.replace("_", " ")}
                    </SelectItem>
                  ))}
                </SelectContent>
              </Select>
            </div>
          </div>
          <div className="grid gap-3 sm:grid-cols-2">
            <div className="space-y-2">
              <Label htmlFor="payment-reference">Reference</Label>
              <Input
                id="payment-reference"
                value={reference}
                onChange={(event) => setReference(event.target.value)}
                placeholder="Receipt / transaction ID"
              />
            </div>
            <div className="space-y-2">
              <Label htmlFor="payment-date">Payment date</Label>
              <Input
                id="payment-date"
                type="date"
                value={paidAt}
                onChange={(event) => setPaidAt(event.target.value)}
              />
            </div>
          </div>
          <div className="space-y-2">
            <Label htmlFor="payment-note">Note</Label>
            <Textarea
              id="payment-note"
              rows={2}
              value={note}
              onChange={(event) => setNote(event.target.value)}
            />
          </div>
        </div>
        <DialogFooter>
          <Button variant="outline" onClick={onClose}>Cancel</Button>
          <Button onClick={submit} disabled={saving || Number(amount) <= 0}>
            {saving ? "Saving…" : "Record payment"}
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  )
}

function PaymentHistoryDialog({ student, onClose }: { student: FeeRow | null; onClose: () => void }) {
  const [payments, setPayments] = useState<FeePayment[] | null>(null)

  useEffect(() => {
    if (!student) return
    let active = true
    setPayments(null)
    api
      .get(`/admin/students/${student.studentId}/payments?limit=100`)
      .then(({ data }) => { if (active) setPayments(data.data as FeePayment[]) })
      .catch(() => { if (active) setPayments([]) })
    return () => { active = false }
  }, [student])

  return (
    <Dialog open={Boolean(student)} onOpenChange={(open) => { if (!open) onClose() }}>
      <DialogContent>
        <DialogHeader>
          <DialogTitle>Payment history</DialogTitle>
        </DialogHeader>
        <div className="space-y-2 py-2">
          {payments === null ? (
            <p className="text-sm text-muted-foreground">Loading…</p>
          ) : payments.length === 0 ? (
            <p className="text-sm text-muted-foreground">No payments recorded yet.</p>
          ) : (
            payments.map((payment) => (
              <div
                key={payment.id}
                className="flex items-center justify-between rounded-md border p-3 text-sm"
              >
                <div>
                  <p className="font-medium">{formatMoney(payment.amount)}</p>
                  <p className="text-xs text-muted-foreground">
                    {payment.method.replace("_", " ")} · {formatDate(payment.paidAt)}
                    {payment.reference ? ` · ${payment.reference}` : ""}
                  </p>
                </div>
                <Receipt className="size-4 text-muted-foreground" />
              </div>
            ))
          )}
        </div>
        <DialogFooter>
          <Button variant="outline" onClick={onClose}>Close</Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  )
}
