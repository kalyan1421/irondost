import { AlertTriangle, ChevronRight } from "lucide-react";
import Link from "next/link";
import { ExpressBadge, PaymentBadge, StatusBadge } from "@/components/status";
import type { Order } from "@/lib/api/types";
import { calendarDate, phone, relativeTime, rupees } from "@/lib/format";
import { cn } from "@/lib/utils";

/** The orders list on a phone: one card per order with what staff scan for, tapping opens the order. */
export function OrderCards({ orders, className }: { orders: Order[]; className?: string }) {
  return (
    <ul aria-label="Orders" className={cn("grid gap-2", className)}>
      {orders.map((o) => {
        const partner = o.deliveryDriver ?? o.pickupDriver;
        return (
          <li key={o.id}>
            <Link
              href={`/orders/${o.id}`}
              className="flex items-center gap-3 rounded-lg border bg-card p-3 transition-colors hover:bg-muted/50 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
            >
              <div className="flex min-w-0 flex-1 flex-col gap-1">
                <div className="flex items-center justify-between gap-2">
                  <span className="flex items-center gap-1.5">
                    <span className="font-mono font-medium">{o.orderNumber}</span>
                    {o.isExpress ? <ExpressBadge /> : null}
                  </span>
                  <StatusBadge status={o.status} />
                </div>
                <div className="flex items-baseline justify-between gap-2">
                  <span className="truncate text-sm font-medium">{o.customer?.name ?? (o.customer ? phone(o.customer.phone) : "—")}</span>
                  <span className="tabular whitespace-nowrap font-semibold">{rupees(o.totalPaise)}</span>
                </div>
                <div className="flex items-center justify-between gap-2 text-xs text-muted-foreground">
                  <span className="truncate">
                    Pickup {calendarDate(o.pickupDate)}
                    {o.pickupSlotLabel ? `, ${o.pickupSlotLabel}` : ""}
                  </span>
                  <span className="flex shrink-0 gap-1">
                    {o.paymentMethod === "COD" ? "Cash" : "Online"} · <PaymentBadge status={o.paymentStatus} />
                  </span>
                </div>
                <div className="text-xs text-muted-foreground">
                  {relativeTime(o.createdAt)}
                  {o.source === "ADMIN" ? " · by phone" : ""}
                  {partner?.name ? ` · ${partner.name}` : ""}
                </div>
                {o.dispatchFailedAt ? (
                  <span className="inline-flex items-center gap-1 text-xs text-amber-700 dark:text-amber-300">
                    <AlertTriangle className="size-3" /> No partner found
                  </span>
                ) : null}
              </div>
              <ChevronRight aria-hidden className="size-4 shrink-0 text-muted-foreground" />
            </Link>
          </li>
        );
      })}
    </ul>
  );
}
