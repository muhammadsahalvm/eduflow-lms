import { cn } from "@/lib/utils"

interface BrandLogoProps {
  size?: number
  full?: boolean
  className?: string
}

/** Supplied A Square mark and full wordmark variants. */
export function BrandLogo({ size = 32, full = false, className }: BrandLogoProps) {
  return (
    <img
      src={full ? "/asquare-logo.png" : "/brand.png"}
      width={full ? size * 3 : size}
      height={size}
      className={cn("shrink-0 object-contain", className)}
      alt={full ? "A Square Technologies" : ""}
      aria-hidden={!full}
    />
  )
}
