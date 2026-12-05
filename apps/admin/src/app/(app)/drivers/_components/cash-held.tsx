import { Badge } from "@/components/ui/badge";
import type { Driver } from "@/lib/api/types";
import { rupees } from "@/lib/format";
import { cn } from "@/lib/utils";

/** Cash a partner collected and has not handed over yet, with a badge when it is above the soft cap in Settings. */
export function CashHeld({ driver }: { driver: Pick<Driver, "cashHeldPaise" | "overCap"> }) {
  return (
    <span className="inline-flex flex-wrap items-center justify-end gap-1.5">
      <span className={cn("tabular", driver.cashHeldPaise === 0 && "text-muted-foreground", driver.overCap && "font-medium")}>{rupees(driver.cashHeldPaise)}</span>
      {driver.overCap ? <Badge variant="destructive">Over cap</Badge> : null}
    </span>
  );
}
