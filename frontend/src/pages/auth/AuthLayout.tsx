import type { ReactNode } from "react"
import { BrandLogo } from "@/components/layout/BrandLogo"
import "@/pages/auth/auth-layout.css"

interface AuthLayoutProps {
  children: ReactNode
  variant?: "centered" | "login"
}

export function AuthLayout({ children, variant = "centered" }: AuthLayoutProps) {
  if (variant === "login") {
    return (
      <div className="auth-login-shell">
        <div className="auth-login-frame">
          <div className="auth-login-split">
            <main className="auth-login-main">
              <div className="auth-login-content">
                <BrandLogo size={44} full className="auth-login-title-logo" />
                <header className="auth-login-heading">
                  <h1>Welcome back!</h1>
                  <p>Sign in to continue to your learning workspace.</p>
                </header>
                {children}
                <p className="auth-login-contact">
                  New to EduFlow? <span>Contact your administrator.</span>
                </p>
              </div>
            </main>
            <section className="auth-login-art-panel" aria-label="Learning illustration">
              <div className="auth-login-art-frame">
                <img
                  className="auth-hero-art"
                  src="/illustrations/learning-undraw.svg"
                  alt="Illustration representing online learning"
                />
              </div>
              <div className="auth-login-story">
                <p className="auth-login-eyebrow">A SPACE TO GROW</p>
                <h2>Turning aspirations into achievements.</h2>
                <p className="auth-login-story-copy">
                  Courses, guidance, and progress—together in one place.
                </p>
              </div>
            </section>
          </div>
        </div>
      </div>
    )
  }

  return (
    <div className="flex min-h-dvh flex-col items-center justify-start gap-8 overflow-y-auto bg-background p-4 pt-safe pb-safe sm:justify-center">
      <div className="animate-page flex flex-col items-center gap-3 pt-4 sm:pt-0">
        <BrandLogo size={58} full className="max-w-[min(100%,240px)]" />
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
