import { cn } from "@/lib/utils"

interface BrandLogoProps {
  size?: number
  className?: string
}

/** EduFlow brand mark: the supplied A Square logo. */
export function BrandLogo({ size = 32, className }: BrandLogoProps) {
  return (
    <img
      src="/brand.png"
      width={size}
      height={size}
      className={cn("shrink-0 object-contain", className)}
      alt=""
      aria-hidden="true"
    />
  )
}
