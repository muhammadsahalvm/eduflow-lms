import { useEffect, useState } from "react"
import { ArrowLeft, Lock, Pencil, ShieldCheck, UserRound, Wallet } from "lucide-react"
import { useNavigate, useParams } from "react-router-dom"
import { toast } from "sonner"
import { api, getErrorMessage } from "@/lib/api"
import { useApi } from "@/hooks/useApi"
import { useListData } from "@/hooks/useListData"
import { PageHeader } from "@/components/shared/PageHeader"
import { DataTable, type Column } from "@/components/shared/DataTable"
import { Pagination } from "@/components/shared/Pagination"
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
import { Checkbox } from "@/components/ui/checkbox"
import { Avatar, AvatarFallback, AvatarImage } from "@/components/ui/avatar"
import { formatDate, formatMoney, fullName, getInitials } from "@/lib/format"
import type {
  FeePayment,
  FeeSummary,
  Student,
  StudentModuleAccessItem,
} from "@/lib/types"

const PAGE_SIZE = 10
const METHODS = ["CASH", "UPI", "CARD", "BANK_TRANSFER", "CHEQUE", "OTHER"]
const STUDENT_STATUSES = ["ACTIVE", "ON_HOLD", "DISCONTINUED"] as const

export function AdminStudentDetailPage() {
  const { id } = useParams<{ id: string }>()
  const navigate = useNavigate()
  const student = useApi<Student>(id ? `/admin/students/${id}` : "", { enabled: Boolean(id) })
  const fee = useApi<FeeSummary>(id ? `/admin/students/${id}/fee` : "", { enabled: Boolean(id) })
  const access = useApi<{ studentId: string; fee: FeeSummary; modules: StudentModuleAccessItem[] }>(
    id ? `/admin/students/${id}/modules/access` : "",
    { enabled: Boolean(id) }
  )
  const [paymentPage, setPaymentPage] = useState(1)
  const payments = useListData<FeePayment>(
    id ? `/admin/students/${id}/payments?page=${paymentPage}&limit=${PAGE_SIZE}` : "",
  )

  const [feeTarget, setFeeTarget] = useState(false)
  const [paymentTarget, setPaymentTarget] = useState(false)
  const [totalFee, setTotalFee] = useState("")
  const [amount, setAmount] = useState("")
  const [method, setMethod] = useState("CASH")
  const [reference, setReference] = useState("")
  const [note, setNote] = useState("")
  const [paidAt, setPaidAt] = useState("")
  const [saving, setSaving] = useState(false)
  const [statusSaving, setStatusSaving] = useState(false)
  const [idTarget, setIdTarget] = useState(false)
  const [admissionNumber, setAdmissionNumber] = useState("")
  const [dirty, setDirty] = useState<Record<string, boolean>>({})
  const [items, setItems] = useState<StudentModuleAccessItem[]>([])

  useEffect(() => {
    if (access.data?.modules) setItems(access.data.modules)
  }, [access.data])

  useEffect(() => {
    if (fee.data) setTotalFee(String(fee.data.totalFee ?? 0))
  }, [fee.data])

  useEffect(() => {
    if (student.data) setAdmissionNumber(student.data.admissionNumber ?? "")
  }, [student.data])

  if (!id) return null
  if (student.error) return <ErrorState message={student.error} onRetry={student.refetch} />

  const s = student.data

  const setItemAllowed = (moduleId: string, allowed: boolean) => {
    setItems((prev) => prev.map((item) => (item.id === moduleId ? { ...item, allowed } : item)))
    setDirty((prev) => ({ ...prev, [moduleId]: allowed }))
  }

  const saveFee = async () => {
    setSaving(true)
    try {
      await api.put(`/admin/students/${id}/fee`, { totalFee: Number(totalFee) })
      toast.success("Total fee updated.")
      fee.refetch()
      access.refetch()
      setFeeTarget(false)
    } catch (err) {
      toast.error(getErrorMessage(err))
    } finally {
      setSaving(false)
    }
  }

  const recordPayment = async () => {
    setSaving(true)
    try {
      await api.post(`/admin/students/${id}/payments`, {
        amount: Number(amount),
        method,
        reference: reference || undefined,
        note: note || undefined,
        paidAt: paidAt ? new Date(paidAt).toISOString() : undefined,
      })
      toast.success("Payment recorded.")
      fee.refetch()
      access.refetch()
      payments.refetch()
      setPaymentTarget(false)
      setAmount("")
      setReference("")
      setNote("")
      setPaidAt("")
    } catch (err) {
      toast.error(getErrorMessage(err))
    } finally {
      setSaving(false)
    }
  }

  const saveAccess = async () => {
    const overrides = Object.entries(dirty).map(([moduleId, allowed]) => ({ moduleId, allowed }))
    if (overrides.length === 0) {
      toast.info("No changes to save.")
      return
    }
    setSaving(true)
    try {
      await api.put(`/admin/students/${id}/modules/access`, { overrides })
      toast.success("Module access saved.")
      setDirty({})
      access.refetch()
    } catch (err) {
      toast.error(getErrorMessage(err))
    } finally {
      setSaving(false)
    }
  }

  const resetModule = async (moduleId: string) => {
    try {
      await api.delete(`/admin/students/${id}/modules/${moduleId}/access`)
      access.refetch()
      toast.success("Module access reset to fee rule.")
    } catch (err) {
      toast.error(getErrorMessage(err))
    }
  }

  const changeStatus = async (nextStatus: string) => {
    if (!nextStatus || nextStatus === s?.user.status) return
    setStatusSaving(true)
    try {
      await api.patch(`/admin/students/${id}/status`, { status: nextStatus })
      const labels: Record<string, string> = {
        ACTIVE: "Student activated.",
        ON_HOLD: "Student put on hold.",
        DISCONTINUED: "Student discontinued.",
      }
      toast.success(labels[nextStatus] ?? "Status updated.")
      student.refetch()
    } catch (err) {
      toast.error(getErrorMessage(err))
    } finally {
      setStatusSaving(false)
    }
  }

  const saveAdmissionNumber = async () => {
    const value = admissionNumber.trim()
    if (!value) {
      toast.error("Student ID cannot be empty.")
      return
    }
    setSaving(true)
    try {
      await api.patch(`/admin/students/${id}`, { admissionNumber: value })
      toast.success("Student ID updated.")
      student.refetch()
      setIdTarget(false)
    } catch (err) {
      toast.error(getErrorMessage(err))
    } finally {
      setSaving(false)
    }
  }

  const paymentColumns: Column<FeePayment>[] = [
    { key: "date", header: "Date", cell: (row) => formatDate(row.paidAt) },
    { key: "amount", header: "Amount", cell: (row) => <span className="font-medium">{formatMoney(row.amount)}</span> },
    { key: "method", header: "Method", cell: (row) => row.method.replace("_", " ") },
    { key: "reference", header: "Reference", cell: (row) => row.reference ?? "—" },
    { key: "note", header: "Note", cell: (row) => row.note ?? "—" },
  ]

  const grouped = items.reduce<Record<string, StudentModuleAccessItem[]>>((acc, item) => {
    if (!acc[item.courseTitle]) acc[item.courseTitle] = []
    acc[item.courseTitle].push(item)
    return acc
  }, {})

  return (
    <div className="space-y-6">
      <PageHeader
        title={s ? fullName(s.user.firstName, s.user.lastName) : "Student"}
        description={s ? `${s.admissionNumber} · ${s.user.email}` : "Loading student…"}
        actions={
          <Button variant="outline" onClick={() => navigate("/admin/students")}>
            <ArrowLeft className="size-4" /> Back to students
          </Button>
        }
      />

      {student.loading && !s ? <div className="text-sm text-muted-foreground">Loading…</div> : null}

      {s ? (
        <>
          <div className="flex flex-wrap items-center gap-4 rounded-lg border bg-card p-5">
            <Avatar className="size-14">
              <AvatarImage src={s.user.profileImage ?? undefined} />
              <AvatarFallback>{getInitials(s.user.firstName, s.user.lastName)}</AvatarFallback>
            </Avatar>
            <div className="min-w-0 flex-1 space-y-1">
              <div className="flex flex-wrap items-center gap-2">
                <h2 className="text-lg font-semibold">{fullName(s.user.firstName, s.user.lastName)}</h2>
                <StatusBadge status={s.user.status} />
              </div>
              <p className="text-sm text-muted-foreground">
                {s.user.email} · {s.user.phone ?? "No phone"} · {s.batch?.name ?? "No batch"}
              </p>
              <p className="text-xs text-muted-foreground">
                Joined {formatDate(s.user.createdAt)} · Gender: {s.gender ?? "—"} · Admission: {s.admissionNumber}
              </p>
            </div>
            <div className="flex flex-wrap items-center gap-2">
              <Select value={s.user.status} onValueChange={(value) => void changeStatus(value ?? "")} disabled={statusSaving}>
                <SelectTrigger className="w-40">
                  <SelectValue placeholder="Status" />
                </SelectTrigger>
                <SelectContent>
                  {STUDENT_STATUSES.map((value) => (
                    <SelectItem key={value} value={value}>
                      {value === "ON_HOLD" ? "On hold" : value[0] + value.slice(1).toLowerCase()}
                    </SelectItem>
                  ))}
                </SelectContent>
              </Select>
              <Button variant="outline" size="sm" onClick={() => setIdTarget(true)}>
                <Pencil className="size-4" /> Edit student ID
              </Button>
              <Button variant="outline" size="sm" onClick={() => navigate("/admin/students")}>
                <UserRound className="size-4" /> Back to list
              </Button>
            </div>
          </div>

          <section className="space-y-3 rounded-lg border bg-card p-5">
            <div>
              <h2 className="text-lg font-semibold">Student information</h2>
              <p className="text-sm text-muted-foreground">Personal and contact details</p>
            </div>
            <div className="grid gap-x-8 gap-y-4 sm:grid-cols-2 lg:grid-cols-3">
              <div><p className="text-xs text-muted-foreground">Email</p><p className="text-sm font-medium">{s.user.email}</p></div>
              <div><p className="text-xs text-muted-foreground">Phone</p><p className="text-sm font-medium">{s.user.phone || "—"}</p></div>
              <div><p className="text-xs text-muted-foreground">Address</p><p className="text-sm font-medium">{s.user.address || "—"}</p></div>
              <div><p className="text-xs text-muted-foreground">Date of birth</p><p className="text-sm font-medium">{s.dateOfBirth ? formatDate(s.dateOfBirth) : "—"}</p></div>
              <div><p className="text-xs text-muted-foreground">Gender</p><p className="text-sm font-medium">{s.gender || "—"}</p></div>
              <div><p className="text-xs text-muted-foreground">Parent / guardian</p><p className="text-sm font-medium">{s.parentName || "—"}</p></div>
              <div><p className="text-xs text-muted-foreground">Parent phone</p><p className="text-sm font-medium">{s.parentPhone || "—"}</p></div>
              <div><p className="text-xs text-muted-foreground">Emergency contact</p><p className="text-sm font-medium">{s.emergencyContact || "—"}</p></div>
              <div><p className="text-xs text-muted-foreground">Admission number</p><p className="text-sm font-medium">{s.admissionNumber}</p></div>
            </div>
          </section>

          <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
            <StatCard title="Attendance" value={`${(s.stats?.attendancePercent ?? 0)}%`} icon={UserRound} tone="info" hint={`${(s.stats?.attendanceRecords ?? 0)} records`} />
            <StatCard title="Assignments" value={(s.stats?.assignmentsSubmitted ?? 0)} icon={ShieldCheck} tone="primary" hint={`Avg ${(s.stats?.averageMarks ?? 0)}`} />
            <StatCard title="Course progress" value={`${(s.stats?.courseProgress ?? 0)}%`} icon={Wallet} tone="success" />
            <StatCard title="Total fee" value={formatMoney(fee.data?.totalFee)} icon={Wallet} tone="neutral" hint={fee.data?.status} />
          </div>

          {/* Fees */}
          <div className="space-y-3">
            <div className="flex items-center justify-between">
              <h2 className="text-lg font-semibold">Fees</h2>
              <div className="flex gap-2">
                <Button size="sm" onClick={() => setFeeTarget(true)}>Set fee</Button>
                <Button size="sm" variant="outline" onClick={() => setPaymentTarget(true)}>Record payment</Button>
              </div>
            </div>
            {fee.error ? <ErrorState message={fee.error} onRetry={fee.refetch} /> : null}
            <div className="grid gap-4 sm:grid-cols-3">
              <StatCard title="Total fee" value={formatMoney(fee.data?.totalFee)} icon={Wallet} tone="primary" />
              <StatCard title="Paid" value={formatMoney(fee.data?.totalPaid)} icon={ShieldCheck} tone="success" hint={`${fee.data?.paymentCount ?? 0} payments`} />
              <StatCard title="Remaining" value={formatMoney(fee.data?.remaining)} icon={Lock} tone={fee.data?.remaining ? "warning" : "success"} hint={fee.data?.status} />
            </div>
            <DataTable columns={paymentColumns} data={payments.data} loading={payments.loading} keyExtractor={(row) => row.id} emptyMessage="No payments recorded yet." />
            <Pagination meta={payments.meta} onPageChange={setPaymentPage} />
          </div>

          {/* Module access */}
          <div className="space-y-3">
            <div className="flex items-center justify-between">
              <h2 className="text-lg font-semibold">Module access</h2>
              <Button size="sm" onClick={() => void saveAccess()} disabled={saving}>Save access changes</Button>
            </div>
            {access.error ? <ErrorState message={access.error} onRetry={access.refetch} /> : null}
            {items.length === 0 ? (
              <p className="text-sm text-muted-foreground">No modules found.</p>
            ) : (
              Object.entries(grouped).map(([courseTitle, modules]) => (
                <div key={courseTitle} className="space-y-2">
                  <p className="text-xs font-semibold uppercase tracking-wide text-muted-foreground">{courseTitle}</p>
                  <div className="rounded-md border bg-card">
                    {modules.map((module) => (
                      <div key={module.id} className="flex items-center justify-between gap-3 border-b p-3 last:border-b-0">
                        <div className="min-w-0">
                          <p className="truncate text-sm font-medium">{module.title}</p>
                          <p className="text-xs text-muted-foreground">
                            {module.source === "GRANT" ? "Manually granted" : module.source === "DENY" ? "Manually locked" : module.source === "PAID" ? "Unlocked via full payment" : "Locked — outstanding fee"}
                          </p>
                          {module.reason ? <p className="text-xs text-muted-foreground">{module.reason}</p> : null}
                        </div>
                        <div className="flex items-center gap-2">
                          <Checkbox checked={module.allowed} onCheckedChange={(checked) => setItemAllowed(module.id, Boolean(checked))} />
                          <Button variant="outline" size="sm" onClick={() => void (async () => {
                            await api.put(`/admin/students/${id}/modules/${module.id}/access`, { allowed: module.allowed })
                            access.refetch()
                          })()}>
                            {module.allowed ? "Lock" : "Unlock"}
                          </Button>
                          <Button variant="ghost" size="sm" onClick={() => void resetModule(module.id)}>Reset</Button>
                        </div>
                      </div>
                    ))}
                  </div>
                </div>
              ))
            )}
          </div>
        </>
      ) : null}

      {/* Edit student ID dialog */}
      <Dialog open={idTarget} onOpenChange={setIdTarget}>
        <DialogContent>
          <DialogHeader><DialogTitle>Edit student ID</DialogTitle></DialogHeader>
          <div className="space-y-2 py-2">
            <Label htmlFor="student-id">Student ID</Label>
            <Input
              id="student-id"
              value={admissionNumber}
              placeholder="e.g. EDF-2026-0001"
              onChange={(e) => setAdmissionNumber(e.target.value)}
            />
            <p className="text-xs text-muted-foreground">
              This admission number is unique and appears on reports and student records.
            </p>
          </div>
          <DialogFooter>
            <Button variant="outline" onClick={() => setIdTarget(false)}>Cancel</Button>
            <Button onClick={() => void saveAdmissionNumber()} disabled={saving || !admissionNumber.trim()}>
              {saving ? "Saving…" : "Save"}
            </Button>
          </DialogFooter>
        </DialogContent>
      </Dialog>

      {/* Set fee dialog */}
      <Dialog open={feeTarget} onOpenChange={setFeeTarget}>
        <DialogContent>
          <DialogHeader><DialogTitle>Set total fee</DialogTitle></DialogHeader>
          <div className="space-y-3 py-2">
            <div className="space-y-2">
              <Label htmlFor="total-fee">Total fee</Label>
              <Input id="total-fee" type="number" min={0} step="0.01" value={totalFee} onChange={(e) => setTotalFee(e.target.value)} />
            </div>
          </div>
          <DialogFooter>
            <Button variant="outline" onClick={() => setFeeTarget(false)}>Cancel</Button>
            <Button onClick={() => void saveFee()} disabled={saving}>{saving ? "Saving…" : "Save"}</Button>
          </DialogFooter>
        </DialogContent>
      </Dialog>

      {/* Record payment dialog */}
      <Dialog open={paymentTarget} onOpenChange={setPaymentTarget}>
        <DialogContent>
          <DialogHeader><DialogTitle>Record payment</DialogTitle></DialogHeader>
          <div className="space-y-3 py-2">
            <div className="grid gap-3 sm:grid-cols-2">
              <div className="space-y-2">
                <Label htmlFor="payment-amount">Amount</Label>
                <Input id="payment-amount" type="number" min="0.01" step="0.01" value={amount} onChange={(e) => setAmount(e.target.value)} />
              </div>
              <div className="space-y-2">
                <Label>Method</Label>
                <Select value={method} onValueChange={(value) => setMethod(value ?? "CASH")}>
                  <SelectTrigger><SelectValue /></SelectTrigger>
                  <SelectContent>
                    {METHODS.map((item) => <SelectItem key={item} value={item}>{item.replace("_", " ")}</SelectItem>)}
                  </SelectContent>
                </Select>
              </div>
            </div>
            <div className="grid gap-3 sm:grid-cols-2">
              <div className="space-y-2">
                <Label htmlFor="payment-reference">Reference</Label>
                <Input id="payment-reference" value={reference} onChange={(e) => setReference(e.target.value)} />
              </div>
              <div className="space-y-2">
                <Label htmlFor="payment-date">Payment date</Label>
                <Input id="payment-date" type="date" value={paidAt} onChange={(e) => setPaidAt(e.target.value)} />
              </div>
            </div>
            <div className="space-y-2">
              <Label htmlFor="payment-note">Note</Label>
              <Textarea id="payment-note" rows={2} value={note} onChange={(e) => setNote(e.target.value)} />
            </div>
          </div>
          <DialogFooter>
            <Button variant="outline" onClick={() => setPaymentTarget(false)}>Cancel</Button>
            <Button onClick={() => void recordPayment()} disabled={saving || Number(amount) <= 0}>{saving ? "Saving…" : "Record payment"}</Button>
          </DialogFooter>
        </DialogContent>
      </Dialog>
    </div>
  )
}
