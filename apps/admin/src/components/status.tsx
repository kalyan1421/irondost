import type { OrderStatus, PaymentStatus } from "@/lib/api/types";
import { PAYMENT, STATUS } from "@/lib/order-status";
import { cn } from "@/lib/utils";

export function StatusBadge({ status, className }: { status: OrderStatus; className?: string }) {
  const meta = STATUS[status];
  return (
    <span
      className={cn(
        "inline-flex items-center whitespace-nowrap rounded-full px-2 py-0.5 text-xs font-medium ring-1 ring-inset",
        meta.className,
        className,
      )}
    >
      {meta.label}
    </span>
  );
}

export function PaymentBadge({ status }: { status: PaymentStatus }) {
  const meta = PAYMENT[status];
  return <span className={cn("text-xs font-medium", meta.className)}>{meta.label}</span>;
}

/** Marks an Express (next-day) order. */
export function ExpressBadge({ className }: { className?: string }) {
  return (
    <span
      title="Express: due back the next day"
      className={cn(
        "inline-flex items-center whitespace-nowrap rounded-full px-2 py-0.5 text-[11px] font-semibold uppercase tracking-wide ring-1 ring-inset",
        "bg-amber-50 text-amber-800 ring-amber-600/30 dark:bg-amber-400/10 dark:text-amber-300 dark:ring-amber-400/30",
        className,
      )}
    >
      Express
    </span>
  );
}

/** Active / inactive dot + label. */
export function ActiveDot({ active, on = "Active", off = "Inactive" }: { active: boolean; on?: string; off?: string }) {
  return (
    <span className="inline-flex items-center gap-1.5 text-sm">
      <span className={cn("size-2 rounded-full", active ? "bg-success" : "bg-muted-foreground/40")} />
      {active ? on : off}
    </span>
  );
}
