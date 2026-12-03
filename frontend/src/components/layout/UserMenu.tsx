import { useAuth } from "@/context/AuthContext"
import { Avatar, AvatarFallback, AvatarImage } from "@/components/ui/avatar"
import { capitalize, fullName, getInitials } from "@/lib/format"

export function UserMenu() {
  const { user } = useAuth()

  if (!user) return null

  return (
    <div className="group relative">
      <Avatar
        size="sm"
        role="img"
        aria-label={`${capitalize(user.role)} profile`}
        tabIndex={0}
        className="outline-none ring-offset-2 focus-visible:ring-2 focus-visible:ring-ring"
      >
        {user.profileImage ? (
          <AvatarImage
            src={user.profileImage}
            alt={fullName(user.firstName, user.lastName)}
          />
        ) : null}
        <AvatarFallback>{getInitials(user.firstName, user.lastName)}</AvatarFallback>
      </Avatar>
      <div className="pointer-events-none absolute right-0 top-full z-50 flex translate-y-1 items-center pt-2 opacity-0 transition-all group-hover:pointer-events-auto group-hover:translate-y-0 group-hover:opacity-100 group-focus-within:pointer-events-auto group-focus-within:translate-y-0 group-focus-within:opacity-100">
        <div className="flex items-center gap-2 whitespace-nowrap rounded-full border border-border bg-card p-1.5 pr-3 shadow-lg">
        <Avatar size="sm">
          {user.profileImage ? (
            <AvatarImage
              src={user.profileImage}
              alt={fullName(user.firstName, user.lastName)}
            />
          ) : null}
          <AvatarFallback>{getInitials(user.firstName, user.lastName)}</AvatarFallback>
        </Avatar>
        <span className="text-sm font-medium">{capitalize(user.role)}</span>
        </div>
      </div>
    </div>
  )
}
