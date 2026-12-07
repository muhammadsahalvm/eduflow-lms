import { useState } from "react"
import { Outlet, useLocation } from "react-router-dom"
import { useAuth } from "@/context/AuthContext"
import {
  Sheet,
  SheetContent,
  SheetDescription,
  SheetTitle,
} from "@/components/ui/sheet"
import { SidebarContent } from "@/components/layout/Sidebar"
import { BottomNav } from "@/components/layout/BottomNav"
import { UserMenu } from "@/components/layout/UserMenu"
import { BrandLogo } from "@/components/layout/BrandLogo"
import { NAV_ITEMS } from "@/lib/nav"

export function AppLayout() {
  const { user } = useAuth()
  const [drawerOpen, setDrawerOpen] = useState(false)
  const location = useLocation()

  const entries = (NAV_ITEMS[user?.role ?? "ADMIN"] ?? []).filter((entry) => {
    if (user?.role !== "ADMIN") return true
    if ("section" in entry) return entry.section !== "Analytics"
    return entry.to !== "/admin/reports" && entry.to !== "/admin/activity" && entry.to !== "/admin/settings"
  })
  const role = (user?.role ?? "ADMIN").toLowerCase()

  return (
    <div className="flex min-h-screen bg-background" data-role={role}>
      <aside className="fixed inset-y-0 left-0 z-30 hidden w-64 border-r bg-card lg:block">
        <SidebarContent entries={entries} />
      </aside>

      <Sheet open={drawerOpen} onOpenChange={setDrawerOpen}>
        <SheetContent side="left" className="w-64 p-0">
          <SheetTitle className="sr-only">Navigation menu</SheetTitle>
          <SheetDescription className="sr-only">
            Application navigation for {user?.role.toLowerCase() ?? "user"}.
          </SheetDescription>
          <SidebarContent entries={entries} onNavigate={() => setDrawerOpen(false)} />
        </SheetContent>
      </Sheet>

      <div className="flex min-w-0 flex-1 flex-col lg:pl-64">
        <header className="sticky top-0 z-20 flex h-14 items-center gap-2 border-b border-border bg-card px-4 pt-safe lg:pt-0">
          <button
            type="button"
            aria-label="Open menu"
            onClick={() => setDrawerOpen(true)}
            className="flex size-9 items-center justify-center rounded-md text-muted-foreground transition-colors hover:bg-muted hover:text-foreground lg:hidden"
          >
            <BrandLogo size={24} />
          </button>
          <div className="flex-1" />
          <UserMenu />
        </header>
        <main key={location.pathname} className="animate-page flex-1 p-4 pb-28 lg:p-6 lg:pb-6">
          <Outlet />
        </main>
      </div>

      <BottomNav entries={entries} />
    </div>
  )
}
