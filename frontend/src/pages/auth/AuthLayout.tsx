import type { ReactNode } from "react"
import { BrandLogo } from "@/components/layout/BrandLogo"

export function AuthLayout({ children }: { children: ReactNode }) {
  return (
    <div className="flex min-h-dvh flex-col items-center justify-start gap-8 overflow-y-auto bg-background p-4 pt-safe pb-safe sm:justify-center">
      <div className="animate-page flex flex-col items-center gap-3 pt-4 sm:pt-0">
        <BrandLogo size={56} />
        <div className="flex flex-col items-center gap-1">
          <h1 className="text-2xl font-medium">EduFlow</h1>
          <p className="label-micro text-muted-foreground">Academy Operating System</p>
        </div>
      </div>
      <div className="animate-page w-full max-w-sm" style={{ animationDelay: "80ms" }}>
        {children}
      </div>
      <p className="pb-safe text-sm text-muted-foreground">
        &copy; {new Date().getFullYear()} EduFlow LMS
      </p>
    </div>
  )
}
