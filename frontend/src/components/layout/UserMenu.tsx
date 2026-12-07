import { useEffect, useState } from "react"
import { Bell, ChevronDown } from "lucide-react"
import { Link } from "react-router-dom"
import { useAuth } from "@/context/AuthContext"
import { Avatar, AvatarFallback, AvatarImage } from "@/components/ui/avatar"
import { api, getErrorMessage } from "@/lib/api"
import { capitalize, fullName, getInitials, timeAgo } from "@/lib/format"

interface FeaturedCourseNotification {
  id: string
  title: string
  body: string
  isRead: boolean
  createdAt: string
}

interface NotificationResponse {
  data: FeaturedCourseNotification[]
}

export function UserMenu() {
  const { user } = useAuth()

  if (!user) return null

  const profileLabel = user.role === "ADMIN" ? "System Administrator" : capitalize(user.role)
  const profilePath = `/${user.role.toLowerCase()}/profile`

  return (
    <div className="flex items-center gap-2">
      {user.role === "ADMIN" ? (
        <AdminNotificationButton />
      ) : user.role === "STUDENT" ? (
        <Link
          to="/student/notifications"
          aria-label="Notifications"
          title="Notifications"
          className="flex size-9 items-center justify-center rounded-full text-foreground transition-colors hover:bg-muted focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
        >
          <Bell className="size-5" />
        </Link>
      ) : null}

      <Link
        to={profilePath}
        aria-label={`${profileLabel} profile`}
        title={profileLabel}
        className="group inline-flex items-center gap-0 rounded-full border border-transparent p-1 transition-all duration-200 hover:gap-2 hover:border-border hover:bg-card hover:shadow-sm focus-visible:gap-2 focus-visible:border-border focus-visible:bg-card focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
      >
        <Avatar size="sm" className="shrink-0">
          {user.profileImage ? (
            <AvatarImage
              src={user.profileImage}
              alt={fullName(user.firstName, user.lastName)}
            />
          ) : null}
          <AvatarFallback>{getInitials(user.firstName, user.lastName)}</AvatarFallback>
        </Avatar>
        <span className="max-w-0 overflow-hidden whitespace-nowrap text-sm font-medium opacity-0 transition-[max-width,opacity] duration-200 group-hover:max-w-52 group-hover:opacity-100 group-focus-visible:max-w-52 group-focus-visible:opacity-100">
          {profileLabel}
        </span>
        <ChevronDown className="size-0 shrink-0 text-muted-foreground opacity-0 transition-all duration-200 group-hover:size-3.5 group-hover:opacity-100 group-focus-visible:size-3.5 group-focus-visible:opacity-100" />
      </Link>
    </div>
  )
}

function AdminNotificationButton() {
  const [open, setOpen] = useState(false)
  const [notifications, setNotifications] = useState<FeaturedCourseNotification[]>([])
  const [loading, setLoading] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const hasUnread = notifications.some((notification) => !notification.isRead)

  useEffect(() => {
    if (!open) return
    let active = true

    const loadNotifications = async () => {
      setLoading(true)
      setError(null)
      try {
        const response = await api.get<NotificationResponse>("/admin/notifications", {
          params: { page: 1, limit: 50 },
        })
        if (active) {
          setNotifications(response.data.data.filter((notification) => notification.title === "Student interested in a course"))
        }
      } catch (fetchError) {
        if (active) setError(getErrorMessage(fetchError, "Notifications could not be loaded."))
      } finally {
        if (active) setLoading(false)
      }
    }

    void loadNotifications()
    const timer = window.setInterval(loadNotifications, 30_000)
    return () => {
      active = false
      window.clearInterval(timer)
    }
  }, [open])

  return (
    <div className="relative">
      <button
        type="button"
        aria-label="Open featured course notifications"
        aria-expanded={open}
        aria-controls="header-notification-panel"
        onClick={() => setOpen((current) => !current)}
        className="relative flex size-9 items-center justify-center rounded-full text-foreground transition-colors hover:bg-muted focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
      >
        <Bell className="size-5" />
        {hasUnread && <span className="absolute right-1.5 top-1.5 size-2 rounded-full bg-primary ring-2 ring-card" />}
      </button>
      {open && (
        <section
          id="header-notification-panel"
          aria-label="Featured course notifications"
          className="absolute right-0 top-full z-50 mt-2 w-[min(22rem,calc(100vw-2rem))] overflow-hidden rounded-2xl border border-border bg-card shadow-xl"
        >
          {error && notifications.length === 0 ? (
            <div className="p-4 text-sm text-muted-foreground">{error}</div>
          ) : loading && notifications.length === 0 ? (
            <div className="p-4 text-sm text-muted-foreground">Loading notifications…</div>
          ) : notifications.length === 0 ? (
            <div className="p-4 text-sm text-muted-foreground">No featured course requests yet.</div>
          ) : (
            <ul className="max-h-80 divide-y divide-border/70 overflow-y-auto overscroll-contain">
              {notifications.map((notification) => (
                <li key={notification.id} className="flex items-start gap-2.5 px-4 py-3">
                  <span className="mt-1.5 size-2 shrink-0 rounded-full bg-primary/70" />
                  <div className="min-w-0 flex-1">
                    <div className="flex items-center justify-between gap-2">
                      <p className="truncate text-sm font-semibold">{notification.title}</p>
                      {!notification.isRead && <span className="shrink-0 text-[10px] font-semibold text-primary">New</span>}
                    </div>
                    <p className="mt-1 text-xs leading-relaxed text-muted-foreground">{notification.body}</p>
                    <time dateTime={notification.createdAt} className="mt-1.5 block text-[10px] text-muted-foreground">
                      {timeAgo(notification.createdAt)}
                    </time>
                  </div>
                </li>
              ))}
            </ul>
          )}
        </section>
      )}
    </div>
  )
}
