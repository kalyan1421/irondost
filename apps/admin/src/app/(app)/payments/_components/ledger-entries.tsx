import { ArrowDownLeft, ChevronRight, Undo2 } from "lucide-react";
import Link from "next/link";
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from "@/components/ui/table";
import type { LedgerEntry, LedgerMethod, LedgerStatus } from "@/lib/api/types";
import { dateTime, phone, rupees } from "@/lib/format";
import { cn } from "@/lib/utils";

const METHOD_LABEL: Record<LedgerMethod, string> = {
  RAZORPAY: "Razorpay",
  CASH: "Cash",
  UPI_SHOP: "UPI to the shop QR",
  BANK_TRANSFER: "Bank transfer / UPI",
};

const STATUS_META: Record<LedgerStatus, { label: string; className: string }> = {
  CREATED: {
    label: "Started",
    className: "bg-zinc-100 text-zinc-700 ring-zinc-500/20 dark:bg-zinc-400/10 dark:text-zinc-400 dark:ring-zinc-400/20",
  },
  CAPTURED: {
    label: "Paid",
    className: "bg-emerald-100 text-emerald-900 ring-emerald-600/20 dark:bg-emerald-400/10 dark:text-emerald-300 dark:ring-emerald-400/20",
  },
  FAILED: {
    label: "Failed",
    className: "bg-red-100 text-red-900 ring-red-600/20 dark:bg-red-400/10 dark:text-red-300 dark:ring-red-400/20",
  },
  REFUNDED: {
    label: "Refunded",
    className: "bg-zinc-100 text-zinc-700 ring-zinc-500/20 dark:bg-zinc-400/10 dark:text-zinc-400 dark:ring-zinc-400/20",
  },
  PENDING: {
    label: "Pending",
    className: "bg-amber-100 text-amber-900 ring-amber-600/20 dark:bg-amber-400/10 dark:text-amber-300 dark:ring-amber-400/20",
  },
  PROCESSED: {
    label: "Refunded",
    className: "bg-emerald-100 text-emerald-900 ring-emerald-600/20 dark:bg-emerald-400/10 dark:text-emerald-300 dark:ring-emerald-400/20",
  },
};

function StatusBadge({ status }: { status: LedgerStatus }) {
  const meta = STATUS_META[status];
  return (
    <span className={cn("inline-flex items-center whitespace-nowrap rounded-full px-2 py-0.5 text-xs font-medium ring-1 ring-inset", meta.className)}>
      {meta.label}
    </span>
  );
}

export function LedgerTable({ items }: { items: LedgerEntry[] }) {
  return (
    <Table>
      <TableHeader>
        <TableRow>
          <TableHead>Time</TableHead>
          <TableHead>Type</TableHead>
          <TableHead>Order</TableHead>
          <TableHead>Customer</TableHead>
          <TableHead>Method</TableHead>
          <TableHead className="text-right">Amount</TableHead>
          <TableHead>Status</TableHead>
          <TableHead>Reference</TableHead>
        </TableRow>
      </TableHeader>
      <TableBody>
        {items.map((e) => {
          const refund = e.kind === "REFUND";
          // No money moved for a checkout that was only started, or an entry that failed.
          const noMoney = e.status === "CREATED" || e.status === "FAILED";
          return (
            <TableRow key={`${e.kind}-${e.id}`}>
              <TableCell className="whitespace-nowrap text-sm">{dateTime(e.occurredAt)}</TableCell>
              <TableCell>
                <span className="inline-flex items-center gap-1.5 whitespace-nowrap text-sm">
                  {refund ? <Undo2 className="size-3.5 text-muted-foreground" /> : <ArrowDownLeft className="size-3.5 text-muted-foreground" />}
                  {refund ? "Refund" : "Payment"}
                </span>
              </TableCell>
              <TableCell>
                <Link href={`/orders/${e.orderId}`} className="font-mono font-medium hover:underline">
                  {e.orderNumber}
                </Link>
              </TableCell>
              <TableCell>
                <div className="font-medium">{e.customerName ?? "—"}</div>
                {e.customerPhone ? <div className="text-xs text-muted-foreground">{phone(e.customerPhone)}</div> : null}
              </TableCell>
              <TableCell className="whitespace-nowrap text-sm">{METHOD_LABEL[e.method]}</TableCell>
              <TableCell className={cn("tabular whitespace-nowrap text-right font-medium", noMoney && "text-muted-foreground line-through")}>
                {refund ? "−" : ""}
                {rupees(e.amountPaise)}
              </TableCell>
              <TableCell>
                <StatusBadge status={e.status} />
              </TableCell>
              <TableCell className="max-w-64 whitespace-normal">
                {e.reference ? <span className="break-all font-mono text-xs">{e.reference}</span> : <span className="text-muted-foreground">—</span>}
                {e.failureReason ? <div className="text-xs text-red-700 dark:text-red-300">{e.failureReason}</div> : null}
                {e.note ? (
                  <div className="line-clamp-2 text-xs text-muted-foreground" title={e.note}>
                    {e.note}
                  </div>
                ) : null}
              </TableCell>
            </TableRow>
          );
        })}
      </TableBody>
    </Table>
  );
}

/** The ledger on a phone: one card per entry, tapping opens its order. */
export function LedgerCards({ items, className }: { items: LedgerEntry[]; className?: string }) {
  return (
    <ul aria-label="Payments and refunds" className={cn("grid gap-2", className)}>
      {items.map((e) => {
        const refund = e.kind === "REFUND";
        const noMoney = e.status === "CREATED" || e.status === "FAILED";
        return (
          <li key={`${e.kind}-${e.id}`}>
            <Link
              href={`/orders/${e.orderId}`}
              className="flex items-center gap-3 rounded-lg border bg-card p-3 transition-colors hover:bg-muted/50 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
            >
              <div className="flex min-w-0 flex-1 flex-col gap-1">
                <div className="flex items-center justify-between gap-2">
                  <span className="inline-flex items-center gap-1.5 text-sm font-medium">
                    {refund ? <Undo2 className="size-3.5 text-muted-foreground" /> : <ArrowDownLeft className="size-3.5 text-muted-foreground" />}
                    {refund ? "Refund" : "Payment"}
                    <span className="font-mono text-muted-foreground">{e.orderNumber}</span>
                  </span>
                  <StatusBadge status={e.status} />
                </div>
                <div className="flex items-baseline justify-between gap-2">
                  <span className="truncate text-sm">{e.customerName ?? (e.customerPhone ? phone(e.customerPhone) : "—")}</span>
                  <span className={cn("tabular whitespace-nowrap font-semibold", noMoney && "text-muted-foreground line-through")}>
                    {refund ? "−" : ""}
                    {rupees(e.amountPaise)}
                  </span>
                </div>
                <div className="text-xs text-muted-foreground">
                  {dateTime(e.occurredAt)} · {METHOD_LABEL[e.method]}
                </div>
                {e.failureReason ? <div className="text-xs text-red-700 dark:text-red-300">{e.failureReason}</div> : null}
              </div>
              <ChevronRight aria-hidden className="size-4 shrink-0 text-muted-foreground" />
            </Link>
          </li>
        );
      })}
    </ul>
  );
}
