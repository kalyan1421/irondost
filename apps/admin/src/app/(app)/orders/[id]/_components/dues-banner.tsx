"use client";

import { Banknote, HandCoins, Wallet } from "lucide-react";
import { useState } from "react";
import { WaiveDialog } from "@/components/dues-dialogs";
import { RecordCashDialog } from "@/components/record-cash-dialog";
import { Button } from "@/components/ui/button";
import type { Order } from "@/lib/api/types";
import { date, rupees } from "@/lib/format";
import { useOrderPayments } from "./refunds";

/** Delivered with money still owed: how much, since when, and the ways to settle it. A waiver shows who let it go and why. */
export function DuesBanner({ order }: { order: Order }) {
  const [dialog, setDialog] = useState<"cash" | "waive" | null>(null);
  const payments = useOrderPayments(order.id);
  const pendingUpi = (payments.data ?? []).find((p) => p.provider === "UPI_SHOP" && p.status === "CREATED");

  if (order.duesWaivedAt) {
    return (
      <div role="status" className="flex items-start gap-3 rounded-lg border bg-muted/40 px-4 py-3">
        <HandCoins className="mt-0.5 size-4 shrink-0 text-muted-foreground" />
        <div className="min-w-0">
          <p className="text-sm font-medium">Dues waived on {date(order.duesWaivedAt)}</p>
          {order.duesWaivedReason ? <p className="text-xs text-muted-foreground">“{order.duesWaivedReason}”</p> : null}
        </div>
      </div>
    );
  }
  if (order.dueState !== "DUE_AFTER_DELIVERY") return null;

  return (
    <div
      role="status"
      className="flex flex-wrap items-center gap-x-3 gap-y-2 rounded-lg border border-amber-300/70 bg-amber-50/60 px-4 py-3 dark:border-amber-400/30 dark:bg-amber-400/5"
    >
      <Wallet className="size-4 shrink-0 text-amber-600 dark:text-amber-300" />
      <div className="min-w-0 flex-1">
        <p className="tabular text-sm font-medium">{rupees(order.amountDuePaise)} still due after delivery</p>
        <p className="text-xs text-muted-foreground">
          {order.deliveredAt ? `Delivered ${date(order.deliveredAt)}. ` : ""}The customer cannot book a new pickup until it is paid or waived.
          {pendingUpi ? " A UPI payment is waiting for you to confirm below." : ""}
        </p>
      </div>
      <Button size="sm" variant="outline" onClick={() => setDialog("cash")}>
        <Banknote /> Record cash
      </Button>
      <Button size="sm" variant="outline" onClick={() => setDialog("waive")}>
        Waive dues
      </Button>
      {dialog === "cash" ? <RecordCashDialog orderId={order.id} orderNumber={order.orderNumber} duePaise={order.amountDuePaise} onClose={() => setDialog(null)} /> : null}
      {dialog === "waive" ? <WaiveDialog orderId={order.id} orderNumber={order.orderNumber} duePaise={order.amountDuePaise} onClose={() => setDialog(null)} /> : null}
    </div>
  );
}
