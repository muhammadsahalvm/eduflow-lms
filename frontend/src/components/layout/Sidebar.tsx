import { useState } from "react"
import { LogOut } from "lucide-react"
import { NavLink, useNavigate } from "react-router-dom"
import { cn } from "@/lib/utils"
import { useAuth } from "@/context/AuthContext"
import { BrandLogo } from "@/components/layout/BrandLogo"
import type { NavEntry } from "@/lib/nav"

interface SidebarContentProps {
  entries: NavEntry[]
  onNavigate?: () => void
}

export function SidebarContent({ entries, onNavigate }: SidebarContentProps) {
  const { logout } = useAuth()
  const navigate = useNavigate()
  const [loggingOut, setLoggingOut] = useState(false)

  const handleLogout = async () => {
    if (loggingOut) return
    setLoggingOut(true)
    await logout()
    onNavigate?.()
    navigate("/login", { replace: true })
  }

  return (
    <div className="flex h-full flex-col">
      <div className="flex h-16 shrink-0 items-center gap-2.5 border-b px-4">
        <BrandLogo size={32} />
        <div className="flex flex-col leading-none">
          <span className="text-[15px] font-medium text-foreground">
            EduFlow
          </span>
          <span className="label-micro mt-1 text-muted-foreground">Academy OS</span>
        </div>
      </div>
      <nav className="flex-1 space-y-0.5 overflow-y-auto p-3">
        {entries.map((entry, index) => {
          if ("section" in entry) {
            return (
              <p
                key={`section-${index}`}
                className="px-2 pt-4 pb-1 text-sm font-medium text-muted-foreground"
              >
                {entry.section}
              </p>
            )
          }
          const Icon = entry.icon
          return (
            <NavLink
              key={entry.to}
              to={entry.to}
              end={entry.to.split("/").length === 2}
              onClick={onNavigate}
              className={({ isActive }) =>
                cn(
                  "flex items-center gap-2.5 rounded-md px-2.5 py-2 text-sm font-medium text-muted-foreground transition-colors hover:bg-muted hover:text-foreground",
                  isActive && "bg-accent-soft text-accent font-medium hover:bg-accent-soft hover:text-accent"
                )
              }
            >
              <Icon className="size-4" />
              {entry.label}
            </NavLink>
          )
        })}
      </nav>
      <div className="shrink-0 border-t border-border/70 p-3">
        <button
          type="button"
          onClick={handleLogout}
          disabled={loggingOut}
          className="flex min-h-11 w-full items-center gap-2.5 rounded-md px-2.5 py-2 text-sm font-semibold text-muted-foreground transition-colors hover:bg-primary hover:text-primary-foreground focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ring disabled:cursor-wait disabled:opacity-70"
        >
          <LogOut className="size-4" />
          {loggingOut ? "Logging out…" : "Log out"}
        </button>
      </div>
    </div>
  )
}
