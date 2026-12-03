import { useEffect, useMemo, useState } from "react"
import { BookOpen, CheckCircle2, KeyRound, MoreHorizontal, Pencil, Plus, Trash2, UserRound } from "lucide-react"
import { toast } from "sonner"
import { api, getErrorMessage } from "@/lib/api"
import { useListData } from "@/hooks/useListData"
import { PageHeader } from "@/components/shared/PageHeader"
import { DataTable, type Column } from "@/components/shared/DataTable"
import { Pagination } from "@/components/shared/Pagination"
import { SearchInput } from "@/components/shared/SearchInput"
import { ConfirmDialog } from "@/components/shared/ConfirmDialog"
import { StatusBadge } from "@/components/shared/StatusBadge"
import { ErrorState } from "@/components/shared/ErrorState"
import { Button } from "@/components/ui/button"
import { Badge } from "@/components/ui/badge"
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
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuItem,
  DropdownMenuSeparator,
  DropdownMenuTrigger,
} from "@/components/ui/dropdown-menu"
import { Avatar, AvatarFallback, AvatarImage } from "@/components/ui/avatar"
import { Checkbox } from "@/components/ui/checkbox"
import { formatDate, fullName, getInitials } from "@/lib/format"
import { attendanceProgress, nextAction } from "@/lib/student-record"
import type { Batch, Student, StudentModuleAccessItem } from "@/lib/types"

const PAGE_SIZE = 10
const GENDERS = ["MALE", "FEMALE", "OTHER"]

interface StudentFormState {
  fullName: string
  email: string
  password: string
  admissionNumber: string
  phone: string
  address: string
  gender: string
  dateOfBirth: string
  parentName: string
  parentPhone: string
  emergencyContact: string
  batchId: string
}

const emptyForm: StudentFormState = {
  fullName: "",
  email: "",
  password: "",
  admissionNumber: "",
  phone: "",
  address: "",
  gender: "",
  dateOfBirth: "",
  parentName: "",
  parentPhone: "",
  emergencyContact: "",
  batchId: "",
}

function cleanOptional(payload: Record<string, unknown>): Record<string, unknown> {
  const cleaned: Record<string, unknown> = {}
  for (const [key, value] of Object.entries(payload)) {
    if (typeof value === "string") {
      if (value.trim() !== "") cleaned[key] = value.trim()
    } else if (value != null) {
      cleaned[key] = value
    }
  }
  return cleaned
}

interface StudentFormDialogProps {
  open: boolean
  onOpenChange: (open: boolean) => void
  student: Student | null
  batches: Batch[]
  onSaved: () => void
}

function StudentFormDialog({ open, onOpenChange, student, batches, onSaved }: StudentFormDialogProps) {
  const isEdit = Boolean(student)
  const [form, setForm] = useState<StudentFormState>(emptyForm)
  const [submitting, setSubmitting] = useState(false)

  const set = <K extends keyof StudentFormState>(key: K, value: StudentFormState[K]) =>
    setForm((prev) => ({ ...prev, [key]: value }))

  useEffect(() => {
    if (!open) return
    setForm(
      student
        ? {
            fullName: fullName(student.user.firstName, student.user.lastName),
            email: student.user.email,
            password: "",
            admissionNumber: student.admissionNumber ?? "",
            phone: student.user.phone ?? "",
            address: student.user.address ?? "",
            gender: student.gender ?? "",
            dateOfBirth: student.dateOfBirth ? student.dateOfBirth.slice(0, 10) : "",
            parentName: student.parentName ?? "",
            parentPhone: student.parentPhone ?? "",
            emergencyContact: student.emergencyContact ?? "",
            batchId: student.batchId ?? "",
          }
        : emptyForm
    )
  }, [open, student])

  const handleSubmit = async () => {
    if (!form.fullName.trim() || !form.email.trim()) {
      toast.error("Full name and email are required.")
      return
    }
    if (!isEdit && !form.password && !form.phone.trim()) {
      toast.error("Phone number is required when no password is set. It is used as the initial password.")
      return
    }
    setSubmitting(true)
    try {
      if (isEdit) {
        await api.patch(`/admin/students/${student!.id}`, {
          ...cleanOptional({
            fullName: form.fullName,
            admissionNumber: form.admissionNumber,
            phone: form.phone,
            address: form.address,
            gender: form.gender,
            dateOfBirth: form.dateOfBirth,
            parentName: form.parentName,
            parentPhone: form.parentPhone,
            emergencyContact: form.emergencyContact,
          }),
        })
        toast.success("Student updated.")
      } else {
        await api.post("/admin/students", {
          fullName: form.fullName.trim(),
          email: form.email.trim(),
          ...(form.password.trim() ? { password: form.password } : {}),
          ...cleanOptional({
            admissionNumber: form.admissionNumber,
            phone: form.phone,
            address: form.address,
            gender: form.gender,
            dateOfBirth: form.dateOfBirth,
            parentName: form.parentName,
            parentPhone: form.parentPhone,
            emergencyContact: form.emergencyContact,
            batchId: form.batchId,
          }),
        })
        toast.success(
          form.password.trim()
            ? "Student created."
            : "Student created. Initial password is their phone number."
        )
      }
      onOpenChange(false)
      onSaved()
    } catch (error) {
      toast.error(getErrorMessage(error))
    } finally {
      setSubmitting(false)
    }
  }

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent className="max-h-[90vh] overflow-y-auto sm:max-w-lg">
        <DialogHeader>
          <DialogTitle>{isEdit ? "Edit Student" : "Add Student"}</DialogTitle>
        </DialogHeader>
        <div className="grid gap-4">
          <div className="space-y-2">
            <Label htmlFor="fullName">Full name</Label>
            <Input
              id="fullName"
              value={form.fullName}
              placeholder="e.g. Arjun Menon"
              onChange={(e) => set("fullName", e.target.value)}
            />
          </div>
          <div className="space-y-2">
            <Label htmlFor="admissionNumber">Student ID</Label>
            <Input
              id="admissionNumber"
              value={form.admissionNumber}
              placeholder="e.g. EDF-2026-0001 or your own ID"
              onChange={(e) => set("admissionNumber", e.target.value)}
            />
            <p className="text-xs text-muted-foreground">
              Admission number shown on reports. Leave blank to generate one automatically.
            </p>
          </div>
          <div className="grid gap-4 sm:grid-cols-2">
            <div className="space-y-2">
              <Label htmlFor="email">Email</Label>
              <Input
                id="email"
                type="email"
                value={form.email}
                disabled={isEdit}
                onChange={(e) => set("email", e.target.value)}
              />
            </div>
            <div className="space-y-2">
              <Label htmlFor="phone">Phone number</Label>
              <Input
                id="phone"
                type="tel"
                value={form.phone}
                placeholder="e.g. 9876543210"
                onChange={(e) => set("phone", e.target.value)}
              />
              {!isEdit ? (
                <p className="text-xs text-muted-foreground">
                  Used to log in. If the password field is blank, this phone number is the credential.
                </p>
              ) : null}
            </div>
          </div>
          {!isEdit ? (
            <div className="space-y-2">
              <Label htmlFor="password">Password (optional)</Label>
              <Input
                id="password"
                type="password"
                value={form.password}
                placeholder="Leave blank to use the phone number"
                onChange={(e) => set("password", e.target.value)}
              />
            </div>
          ) : null}
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
            <div className="space-y-2">
              <Label>Gender</Label>
              <Select value={form.gender} onValueChange={(v) => set("gender", v ?? "")}>
                <SelectTrigger className="w-full">
                  <SelectValue placeholder="Select gender" />
                </SelectTrigger>
                <SelectContent>
                  <SelectItem value="">None</SelectItem>
                  {GENDERS.map((g) => (
                    <SelectItem key={g} value={g}>
                      {g[0] + g.slice(1).toLowerCase()}
                    </SelectItem>
                  ))}
                </SelectContent>
              </Select>
            </div>
            <div className="space-y-2">
              <Label htmlFor="dob">Date of birth</Label>
              <Input
                id="dob"
                type="date"
                value={form.dateOfBirth}
                onChange={(e) => set("dateOfBirth", e.target.value)}
              />
            </div>
          </div>
          <div className="space-y-2">
            <Label htmlFor="address">Address</Label>
            <Textarea
              id="address"
              value={form.address}
              onChange={(e) => set("address", e.target.value)}
            />
          </div>
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
            <div className="space-y-2">
              <Label>Batch</Label>
              <Select value={form.batchId} onValueChange={(v) => set("batchId", v ?? "")}>
                <SelectTrigger className="w-full">
                  <SelectValue placeholder="Select batch" />
                </SelectTrigger>
                <SelectContent>
                  <SelectItem value="">None</SelectItem>
                  {batches.map((batch) => (
                    <SelectItem key={batch.id} value={batch.id}>
                      {batch.name} ({batch.code})
                    </SelectItem>
                  ))}
                </SelectContent>
              </Select>
            </div>
            <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
              <div className="space-y-2">
                <Label htmlFor="parentName">Parent name</Label>
                <Input
                  id="parentName"
                  value={form.parentName}
                  onChange={(e) => set("parentName", e.target.value)}
                />
              </div>
              <div className="space-y-2">
                <Label htmlFor="parentPhone">Parent phone</Label>
                <Input
                  id="parentPhone"
                  value={form.parentPhone}
                  onChange={(e) => set("parentPhone", e.target.value)}
                />
              </div>
            </div>
            <div className="space-y-2">
              <Label htmlFor="emergencyContact">Emergency contact</Label>
              <Input
                id="emergencyContact"
                value={form.emergencyContact}
                onChange={(e) => set("emergencyContact", e.target.value)}
                placeholder="Phone or name"
              />
            </div>
          </div>
        </div>
        <DialogFooter>
          <Button variant="outline" onClick={() => onOpenChange(false)} disabled={submitting}>
            Cancel
          </Button>
          <Button onClick={handleSubmit} disabled={submitting}>
            {submitting ? "Saving…" : isEdit ? "Save changes" : "Create student"}
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  )
}

interface AssignBatchDialogProps {
  open: boolean
  onOpenChange: (open: boolean) => void
  student: Student | null
  batches: Batch[]
  onSaved: () => void
}

function AssignBatchDialog({ open, onOpenChange, student, batches, onSaved }: AssignBatchDialogProps) {
  const [batchId, setBatchId] = useState("")
  const [submitting, setSubmitting] = useState(false)

  const handleSubmit = async () => {
    if (!batchId) return
    setSubmitting(true)
    try {
      await api.patch(`/admin/students/${student!.id}/batch`, { batchId })
      toast.success("Batch assigned.")
      onOpenChange(false)
      onSaved()
    } catch (error) {
      toast.error(getErrorMessage(error))
    } finally {
      setSubmitting(false)
    }
  }

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent className="sm:max-w-md">
        <DialogHeader>
          <DialogTitle>Assign batch to {student ? fullName(student.user.firstName, student.user.lastName) : ""}</DialogTitle>
        </DialogHeader>
        <div className="space-y-2">
          <Label>Batch</Label>
          <Select value={batchId} onValueChange={(v) => setBatchId(v ?? "")}>
            <SelectTrigger className="w-full">
              <SelectValue placeholder="Select batch" />
            </SelectTrigger>
            <SelectContent>
              {batches.map((batch) => (
                <SelectItem key={batch.id} value={batch.id}>
                  {batch.name} ({batch.code})
                </SelectItem>
              ))}
            </SelectContent>
          </Select>
        </div>
        <DialogFooter>
          <Button variant="outline" onClick={() => onOpenChange(false)} disabled={submitting}>
            Cancel
          </Button>
          <Button onClick={handleSubmit} disabled={!batchId || submitting}>
            {submitting ? "Assigning…" : "Assign"}
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  )
}

interface ResetPasswordDialogProps {
  open: boolean
  onOpenChange: (open: boolean) => void
  student: Student | null
  onSaved: () => void
}

function ResetPasswordDialog({ open, onOpenChange, student, onSaved }: ResetPasswordDialogProps) {
  const [password, setPassword] = useState("")
  const [submitting, setSubmitting] = useState(false)

  const handleSubmit = async () => {
    if (password.length < 8) {
      toast.error("Password must be at least 8 characters.")
      return
    }
    setSubmitting(true)
    try {
      await api.post(`/admin/students/${student!.id}/reset-password`, { password })
      toast.success("Password reset.")
      onOpenChange(false)
      onSaved()
    } catch (error) {
      toast.error(getErrorMessage(error))
    } finally {
      setSubmitting(false)
    }
  }

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent className="sm:max-w-md">
        <DialogHeader>
          <DialogTitle>Reset password</DialogTitle>
        </DialogHeader>
        <div className="space-y-2">
          <Label htmlFor="newPassword">New password</Label>
          <Input
            id="newPassword"
            type="password"
            value={password}
            onChange={(e) => setPassword(e.target.value)}
          />
        </div>
        <DialogFooter>
          <Button variant="outline" onClick={() => onOpenChange(false)} disabled={submitting}>
            Cancel
          </Button>
          <Button onClick={handleSubmit} disabled={password.length < 8 || submitting}>
            {submitting ? "Resetting…" : "Reset password"}
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  )
}

export function AdminStudentsPage() {
  const [page, setPage] = useState(1)
  const [search, setSearch] = useState("")
  const [debouncedSearch, setDebouncedSearch] = useState("")
  const [status, setStatus] = useState("")
  const [batchId, setBatchId] = useState("")
  const [gender, setGender] = useState("")

  const [formOpen, setFormOpen] = useState(false)
  const [editingStudent, setEditingStudent] = useState<Student | null>(null)
  const [assigningStudent, setAssigningStudent] = useState<Student | null>(null)
  const [resetStudent, setResetStudent] = useState<Student | null>(null)
  const [deletingStudent, setDeletingStudent] = useState<Student | null>(null)
  const [statusTarget, setStatusTarget] = useState<{ student: Student; status: string } | null>(null)
  const [moduleAccessStudent, setModuleAccessStudent] = useState<Student | null>(null)
  const [mutating, setMutating] = useState(false)

  const batches = useListData<Batch>(
    "/admin/batches?page=1&limit=100&status=ACTIVE",
    []
  )

  const query = useMemo(() => {
    const params = new URLSearchParams({ page: String(page), limit: String(PAGE_SIZE) })
    if (debouncedSearch) params.set("search", debouncedSearch)
    if (status) params.set("status", status)
    if (batchId) params.set("batchId", batchId)
    if (gender) params.set("gender", gender)
    return `/admin/students?${params.toString()}`
  }, [page, debouncedSearch, status, batchId, gender])

  const { data: students, meta, loading, error, refetch } = useListData<Student>(query)

  const debounce = useMemo(() => {
    let timer: ReturnType<typeof setTimeout> | undefined
    return (value: string) => {
      if (timer) clearTimeout(timer)
      timer = setTimeout(() => setDebouncedSearch(value), 300)
    }
  }, [])

  const changeStatus = async (student: Student, nextStatus: string) => {
    setMutating(true)
    try {
      await api.patch(`/admin/students/${student.id}/status`, { status: nextStatus })
      const labels: Record<string, string> = {
        ACTIVE: "activated",
        ON_HOLD: "put on hold",
        DISCONTINUED: "discontinued",
      }
      toast.success(`Student ${labels[nextStatus] ?? nextStatus.toLowerCase()}.`)
      refetch()
    } catch (err) {
      toast.error(getErrorMessage(err))
    } finally {
      setMutating(false)
      setStatusTarget(null)
    }
  }

  const deleteStudent = async () => {
    if (!deletingStudent) return
    setMutating(true)
    try {
      await api.delete(`/admin/students/${deletingStudent.id}`)
      toast.success("Student deleted.")
      refetch()
    } catch (err) {
      toast.error(getErrorMessage(err))
    } finally {
      setMutating(false)
      setDeletingStudent(null)
    }
  }

  const columns: Column<Student>[] = [
    {
      key: "student",
      header: "Student",
      cell: (s) => (
        <div className="flex items-center gap-3">
          <Avatar>
            <AvatarImage src={s.user.profileImage ?? undefined} />
            <AvatarFallback>{getInitials(s.user.firstName, s.user.lastName)}</AvatarFallback>
          </Avatar>
          <div className="min-w-0">
            <p className="truncate text-sm font-medium">
               <a href={`/admin/students/${s.id}`} className="text-primary hover:underline">
                 {fullName(s.user.firstName, s.user.lastName)}
               </a>
            </p>
            <p className="truncate text-xs text-muted-foreground">{s.user.email}</p>
          </div>
        </div>
      ),
    },
    {
      key: "batch",
      header: "Batch",
      cell: (s) =>
        s.batch ? (
          <Badge variant="outline">{s.batch.name}</Badge>
        ) : (
          <span className="text-sm text-muted-foreground">Not set</span>
        ),
    },
    {
      key: "attendance",
      header: "Attendance",
      cell: (s) => {
        const present = s.attendanceSummary.PRESENT ?? 0
        const percent =
          s.attendanceCount === 0 ? 0 : Math.round((present / s.attendanceCount) * 100)
        return (
          <span className="text-sm">
            {percent}%{" "}
            <span className="text-xs text-muted-foreground">({s.attendanceCount} days)</span>
          </span>
        )
      },
    },
    {
      key: "progress",
      header: "Progress",
      cell: (s) => {
        const percent = attendanceProgress(s)
        return (
          <div className="flex items-center gap-2">
            <div className="h-1.5 w-16 overflow-hidden rounded-full bg-muted">
              <div className="h-full rounded-full bg-info" style={{ width: `${percent}%` }} />
            </div>
            <span className="stat-value text-xs">{percent}%</span>
          </div>
        )
      },
    },
    {
      key: "nextAction",
      header: "Next action",
      cell: (s) => <span className="text-sm text-muted-foreground">{nextAction(s)}</span>,
    },
    {
      key: "status",
      header: "Status",
      cell: (s) => <StatusBadge status={s.user.status} />,
    },
    {
      key: "joined",
      header: "Joined",
      cell: (s) => <span className="text-sm">{formatDate(s.user.createdAt)}</span>,
    },
    {
      key: "actions",
      header: "",
      className: "w-12 text-right",
      cell: (s) => (
        <DropdownMenu>
          <DropdownMenuTrigger
            render={<Button variant="ghost" size="icon-sm" aria-label="Actions" />}
          >
            <MoreHorizontal />
          </DropdownMenuTrigger>
          <DropdownMenuContent align="end">
            <DropdownMenuItem
              onClick={() => {
                setEditingStudent(s)
                setFormOpen(true)
              }}
            >
              <Pencil /> Edit
            </DropdownMenuItem>
            <DropdownMenuItem onClick={() => setAssigningStudent(s)}>
              <UserRound /> Assign batch
            </DropdownMenuItem>
            <DropdownMenuItem onClick={() => setModuleAccessStudent(s)}>
              <BookOpen /> Module access
            </DropdownMenuItem>
            <DropdownMenuItem onClick={() => setResetStudent(s)}>
              <KeyRound /> Reset password
            </DropdownMenuItem>
            <DropdownMenuSeparator />
            {s.user.status !== "ACTIVE" ? (
              <DropdownMenuItem onClick={() => setStatusTarget({ student: s, status: "ACTIVE" })}>
                <CheckCircle2 /> Activate
              </DropdownMenuItem>
            ) : null}
            {s.user.status !== "ON_HOLD" ? (
              <DropdownMenuItem onClick={() => setStatusTarget({ student: s, status: "ON_HOLD" })}>
                <UserRound /> Put on hold
              </DropdownMenuItem>
            ) : null}
            {s.user.status !== "DISCONTINUED" ? (
              <DropdownMenuItem onClick={() => setStatusTarget({ student: s, status: "DISCONTINUED" })}>
                <UserRound /> Discontinue
              </DropdownMenuItem>
            ) : null}
            <DropdownMenuSeparator />
            <DropdownMenuItem variant="destructive" onClick={() => setDeletingStudent(s)}>
              <Trash2 /> Delete
            </DropdownMenuItem>
          </DropdownMenuContent>
        </DropdownMenu>
      ),
    },
  ]

  if (error && students.length === 0) {
    return (
      <div className="space-y-6">
        <PageHeader
          title="Students"
          description="Manage student accounts and batches."
          actions={
            <Button onClick={() => setFormOpen(true)}>
              <Plus /> Add student
            </Button>
          }
        />
        <ErrorState message={error} onRetry={refetch} />
      </div>
    )
  }

  return (
    <div className="space-y-6">
      <PageHeader
        title="Students"
        description="Manage student accounts and batches."
        actions={
          <Button onClick={() => { setEditingStudent(null); setFormOpen(true) }}>
            <Plus /> Add student
          </Button>
        }
      />

      <div className="flex flex-wrap items-center gap-2">
        <SearchInput
          value={search}
          onChange={(value) => {
            setSearch(value)
            debounce(value)
          }}
          placeholder="Search by name, email or student ID…"
          className="w-full sm:w-72"
        />
        <Select value={status} onValueChange={(v) => { setStatus(v ?? ""); setPage(1) }}>
          <SelectTrigger>
            <SelectValue placeholder="Status" />
          </SelectTrigger>
          <SelectContent>
            <SelectItem value="">All statuses</SelectItem>
            <SelectItem value="ACTIVE">Active</SelectItem>
            <SelectItem value="ON_HOLD">On hold</SelectItem>
            <SelectItem value="DISCONTINUED">Discontinued</SelectItem>
          </SelectContent>
        </Select>
        <Select value={gender} onValueChange={(v) => { setGender(v ?? ""); setPage(1) }}>
          <SelectTrigger>
            <SelectValue placeholder="Gender" />
          </SelectTrigger>
          <SelectContent>
            <SelectItem value="">All genders</SelectItem>
            {GENDERS.map((g) => (
              <SelectItem key={g} value={g}>
                {g[0] + g.slice(1).toLowerCase()}
              </SelectItem>
            ))}
          </SelectContent>
        </Select>
        <Select value={batchId} onValueChange={(v) => { setBatchId(v ?? ""); setPage(1) }}>
          <SelectTrigger>
            <SelectValue placeholder="Batch" />
          </SelectTrigger>
          <SelectContent>
            <SelectItem value="">All batches</SelectItem>
            {batches.data.map((batch) => (
              <SelectItem key={batch.id} value={batch.id}>
                {batch.name}
              </SelectItem>
            ))}
          </SelectContent>
        </Select>
      </div>

      <DataTable
        columns={columns}
        data={students}
        keyExtractor={(s) => s.id}
        loading={loading}
        emptyMessage="No students found."
        emptyAction={
          <Button variant="outline" onClick={() => { setEditingStudent(null); setFormOpen(true) }}>
            <Plus /> Add your first student
          </Button>
        }
      />

      <Pagination meta={meta} onPageChange={setPage} />

      <StudentFormDialog
        open={formOpen}
        onOpenChange={setFormOpen}
        student={editingStudent}
        batches={batches.data}
        onSaved={refetch}
      />

      <AssignBatchDialog
        open={Boolean(assigningStudent)}
        onOpenChange={(open) => { if (!open) setAssigningStudent(null) }}
        student={assigningStudent}
        batches={batches.data}
        onSaved={refetch}
      />

      <ResetPasswordDialog
        open={Boolean(resetStudent)}
        onOpenChange={(open) => { if (!open) setResetStudent(null) }}
        student={resetStudent}
        onSaved={refetch}
      />

      <ConfirmDialog
        open={Boolean(statusTarget)}
        onOpenChange={(open) => { if (!open) setStatusTarget(null) }}
        title={
          statusTarget?.status === "ACTIVE"
            ? "Activate student"
            : statusTarget?.status === "ON_HOLD"
              ? "Put student on hold"
              : "Discontinue student"
        }
        description={
          statusTarget
            ? statusTarget.status === "ACTIVE"
              ? `${fullName(statusTarget.student.user.firstName, statusTarget.student.user.lastName)} will be able to sign in again.`
              : statusTarget.status === "ON_HOLD"
                ? `${fullName(statusTarget.student.user.firstName, statusTarget.student.user.lastName)} will be paused and unable to sign in until reactivated.`
                : `${fullName(statusTarget.student.user.firstName, statusTarget.student.user.lastName)} will be marked discontinued and unable to sign in. Their records stay intact.`
            : undefined
        }
        confirmLabel={
          statusTarget?.status === "ACTIVE"
            ? "Activate"
            : statusTarget?.status === "ON_HOLD"
              ? "Put on hold"
              : "Discontinue"
        }
        destructive={statusTarget?.status === "DISCONTINUED"}
        onConfirm={() => changeStatus(statusTarget!.student, statusTarget!.status)}
      />

      <ConfirmDialog
        open={Boolean(deletingStudent)}
        onOpenChange={(open) => { if (!open) setDeletingStudent(null) }}
        title="Delete student"
        description={
          deletingStudent
            ? `Delete ${fullName(deletingStudent.user.firstName, deletingStudent.user.lastName)}? This will remove their account and all related data. This action cannot be undone.`
            : undefined
        }
        confirmLabel="Delete"
        destructive
        onConfirm={deleteStudent}
      />

      <ModuleAccessDialog
        student={moduleAccessStudent}
        onClose={() => setModuleAccessStudent(null)}
        onSaved={refetch}
      />

      {mutating ? <span className="sr-only">Working…</span> : null}
    </div>
  )
}

function ModuleAccessDialog({
  student,
  onClose,
  onSaved,
}: {
  student: Student | null
  onClose: () => void
  onSaved: () => void
}) {
  const [items, setItems] = useState<StudentModuleAccessItem[]>([])
  const [loading, setLoading] = useState(false)
  const [savingId, setSavingId] = useState<string | null>(null)
  const [savingAll, setSavingAll] = useState(false)
  const [dirty, setDirty] = useState<Record<string, boolean>>({})

  const loadAccess = async () => {
    if (!student) return
    setLoading(true)
    try {
      const { data } = await api.get(`/admin/students/${student.id}/modules/access`)
      setItems((data.data?.modules as StudentModuleAccessItem[]) ?? [])
      const nextDirty: Record<string, boolean> = {}
      setDirty(nextDirty)
    } catch (err) {
      toast.error(getErrorMessage(err))
    } finally {
      setLoading(false)
    }
  }

  useEffect(() => {
    if (student) {
      setItems([])
      setDirty({})
      void loadAccess()
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [student])

  const grouped = items.reduce<Record<string, StudentModuleAccessItem[]>>((acc, item) => {
    if (!acc[item.courseTitle]) acc[item.courseTitle] = []
    acc[item.courseTitle].push(item)
    return acc
  }, {})

  const setItemAllowed = (moduleId: string, allowed: boolean) => {
    setItems((prev) => prev.map((item) => (item.id === moduleId ? { ...item, allowed } : item)))
    setDirty((prev) => ({ ...prev, [moduleId]: allowed }))
  }

  const saveSingle = async (moduleId: string, allowed: boolean) => {
    if (!student) return
    setSavingId(moduleId)
    try {
      await api.put(`/admin/students/${student.id}/modules/${moduleId}/access`, { allowed })
      toast.success(allowed ? "Module unlocked." : "Module locked.")
      await loadAccess()
    } catch (err) {
      toast.error(getErrorMessage(err))
    } finally {
      setSavingId(null)
    }
  }

  const saveAll = async () => {
    if (!student) return
    const overrides = Object.entries(dirty).map(([moduleId, allowed]) => ({
      moduleId,
      allowed,
    }))
    setSavingAll(true)
    try {
      if (overrides.length > 0) {
        await api.put(`/admin/students/${student.id}/modules/access`, { overrides })
      }
      toast.success("Module access saved.")
      await loadAccess()
      onSaved()
    } catch (err) {
      toast.error(getErrorMessage(err))
    } finally {
      setSavingAll(false)
    }
  }

  const resetModule = async (moduleId: string) => {
    if (!student) return
    try {
      await api.delete(`/admin/students/${student.id}/modules/${moduleId}/access`)
      await loadAccess()
      toast.success("Module access reset to fee rule.")
    } catch (err) {
      toast.error(getErrorMessage(err))
    }
  }

  const entries = Object.entries(grouped) as [string, StudentModuleAccessItem[]][]

  return (
    <Dialog open={Boolean(student)} onOpenChange={(open) => { if (!open) onClose() }}>
      <DialogContent className="max-h-[85vh] overflow-y-auto sm:max-w-2xl">
        <DialogHeader>
          <DialogTitle>Module access</DialogTitle>
        </DialogHeader>
        <div className="space-y-4 py-2">
          {loading ? (
            <p className="text-sm text-muted-foreground">Loading modules…</p>
          ) : items.length === 0 ? (
            <p className="text-sm text-muted-foreground">
              No modules found. Modules will follow the fee-based default for this student.
            </p>
          ) : (
            entries.map(([courseTitle, modules]) => (
              <div key={courseTitle} className="space-y-2">
                <p className="text-xs font-semibold uppercase tracking-wide text-muted-foreground">
                  {courseTitle}
                </p>
                <div className="rounded-md border bg-card">
                  {modules.map((module) => (
                    <div
                      key={module.id}
                      className="flex items-center justify-between gap-3 border-b p-3 last:border-b-0"
                    >
                      <div className="min-w-0">
                        <p className="truncate text-sm font-medium">{module.title}</p>
                        <p className="text-xs text-muted-foreground">
                          {module.source === "GRANT"
                            ? "Manually granted"
                            : module.source === "DENY"
                              ? "Manually locked"
                              : module.source === "PAID"
                                ? "Unlocked via full payment"
                                : "Locked — outstanding fee"}
                        </p>
                        {module.reason ? (
                          <p className="text-xs text-muted-foreground">{module.reason}</p>
                        ) : null}
                      </div>
                      <div className="flex items-center gap-2">
                        <Checkbox
                          checked={module.allowed}
                          onCheckedChange={(checked) => {
                            setItemAllowed(module.id, Boolean(checked))
                          }}
                        />
                        <Button
                          variant="outline"
                          size="sm"
                          disabled={savingId === module.id}
                          onClick={() => void saveSingle(module.id, module.allowed)}
                        >
                          {savingId === module.id ? "Saving…" : module.allowed ? "Lock" : "Unlock"}
                        </Button>
                        <Button
                          variant="ghost"
                          size="sm"
                          onClick={() => void resetModule(module.id)}
                        >
                          Reset
                        </Button>
                      </div>
                    </div>
                  ))}
                </div>
              </div>
            ))
          )}
        </div>
        <DialogFooter>
          <Button variant="outline" onClick={onClose}>Close</Button>
          <Button onClick={() => void saveAll()} disabled={savingAll}>
            Save access changes
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  )
}
