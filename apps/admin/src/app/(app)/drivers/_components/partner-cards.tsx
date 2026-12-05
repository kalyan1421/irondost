import { AlertTriangle, ChevronRight } from "lucide-react";
import Link from "next/link";
import type { Driver } from "@/lib/api/types";
import { phone, relativeTime } from "@/lib/format";
import { cn } from "@/lib/utils";
import { CashHeld } from "./cash-held";

const PILL = "inline-flex items-center whitespace-nowrap rounded-full px-2 py-0.5 text-xs font-medium ring-1 ring-inset";
const PILL_TONE = {
  Online: "bg-emerald-100 text-emerald-900 ring-emerald-600/20 dark:bg-emerald-400/10 dark:text-emerald-300 dark:ring-emerald-400/20",
  Offline: "bg-zinc-100 text-zinc-700 ring-zinc-500/20 dark:bg-zinc-400/10 dark:text-zinc-400 dark:ring-zinc-400/20",
  Inactive: "bg-transparent text-muted-foreground ring-border",
} as const;

function partnerState(d: Driver): keyof typeof PILL_TONE {
  if (!d.isActive) return "Inactive";
  return d.isOnline ? "Online" : "Offline";
}

/** Partners on a phone: one card per partner, tapping opens the edit dialog. */
export function PartnerCards({
  drivers,
  problemOf,
  maxLegs,
  onOpen,
  className,
}: {
  drivers: Driver[];
  /** Why dispatch skips this partner right now, if it does. */
  problemOf: (d: Driver) => string | null;
  maxLegs: number | null;
  onOpen: (d: Driver) => void;
  className?: string;
}) {
  return (
    <ul aria-label="Delivery partners" className={cn("grid gap-2", className)}>
      {drivers.map((d) => {
        const state = partnerState(d);
        const problem = problemOf(d);
        const atLimit = maxLegs !== null && d.isActive && d.activeLegs >= maxLegs;
        return (
          <li key={d.id} className={cn("rounded-lg border bg-card", !d.isActive && "text-muted-foreground")}>
            <button
              type="button"
              onClick={() => onOpen(d)}
              aria-label={`Open ${d.name ?? "partner"}`}
              className="flex w-full items-center gap-3 rounded-lg p-3 text-left transition-colors hover:bg-muted/50 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
            >
              <div className="flex min-w-0 flex-1 flex-col gap-1">
                <div className="flex items-center justify-between gap-2">
                  <span className="truncate font-medium">{d.name ?? "Unnamed partner"}</span>
                  <span className={cn(PILL, PILL_TONE[state])}>{state}</span>
                </div>
                <div className="flex items-center justify-between gap-2 text-xs text-muted-foreground">
                  <span className="tabular">{phone(d.phone)}</span>
                  <span className="tabular">
                    {d.activeLegs} active {d.activeLegs === 1 ? "task" : "tasks"}
                    {atLimit ? " · at limit" : ""}
                  </span>
                </div>
                <div className="text-xs text-muted-foreground">
                  {d.vehicleNumber ? <span className="font-mono">{d.vehicleNumber} · </span> : null}
                  Location {d.locationUpdatedAt ? relativeTime(d.locationUpdatedAt) : "never"}
                </div>
                {d.cashHeldPaise > 0 ? (
                  <div className="flex items-center justify-between gap-2 text-xs text-muted-foreground">
                    <span>Cash held</span>
                    <CashHeld driver={d} />
                  </div>
                ) : null}
                {problem ? (
                  <span className="flex items-center gap-1 text-xs text-foreground">
                    <AlertTriangle className="size-3 shrink-0 text-warning" aria-hidden />
                    {problem}, not offered orders
                  </span>
                ) : null}
              </div>
              <ChevronRight aria-hidden className="size-4 shrink-0 text-muted-foreground" />
            </button>
            <div className="border-t px-3 py-2">
              <Link href={`/orders?tab=all&driver=${d.id}`} className="text-xs text-primary hover:underline">
                Orders
              </Link>
            </div>
          </li>
        );
      })}
    </ul>
  );
}
