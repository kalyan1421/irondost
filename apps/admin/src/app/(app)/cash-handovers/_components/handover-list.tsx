"use client";

import { AlertTriangle, CheckCircle2, Clock } from "lucide-react";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Card, CardContent } from "@/components/ui/card";
import type { CashHandover } from "@/lib/api/types";
import { calendarDate, dateTime, phone, rupees } from "@/lib/format";
import Link from "next/link";

export function HandoverStatus({ handover }: { handover: CashHandover }) {
  if (handover.status === "PENDING") {
    return (
      <Badge variant="outline" className="gap-1">
        <Clock className="size-3" aria-hidden /> Waiting to be counted
      </Badge>
    );
  }
  if (handover.status === "RECEIVED") {
    return (
      <Badge variant="secondary" className="gap-1">
        <CheckCircle2 className="size-3 text-success" aria-hidden /> Received
      </Badge>
    );
  }
  return (
    <Badge variant="destructive" className="gap-1">
      <AlertTriangle className="size-3" aria-hidden /> Disputed
    </Badge>
  );
}

/** One handover: partner, day, amount, the orders it covers and (pending) the button to count it. */
export function HandoverCard({ handover: h, onReceive }: { handover: CashHandover; onReceive?: (h: CashHandover) => void }) {
  return (
    <Card>
      <CardContent className="grid gap-3">
        <div className="flex flex-wrap items-start justify-between gap-3">
          <div className="grid gap-0.5">
            <div className="font-medium">{h.driver.name ?? "Unnamed partner"}</div>
            <div className="tabular text-xs text-muted-foreground">
              {phone(h.driver.phone)} · {calendarDate(h.businessDate)} · handed over {dateTime(h.createdAt)}
            </div>
          </div>
          <div className="grid justify-items-end gap-1">
            <span className="tabular text-xl font-semibold">{rupees(h.amountPaise)}</span>
            <HandoverStatus handover={h} />
          </div>
        </div>
        {h.status === "DISPUTED" ? (
          <p className="text-sm font-medium text-destructive">
            Counted {rupees(h.receivedAmountPaise ?? 0)} of {rupees(h.amountPaise)} ({rupees(Math.abs(h.amountPaise - (h.receivedAmountPaise ?? 0)))}{" "}
            {(h.receivedAmountPaise ?? 0) < h.amountPaise ? "short" : "over"})
          </p>
        ) : null}
        {h.status !== "PENDING" ? (
          <p className="text-xs text-muted-foreground">
            {h.status === "RECEIVED" ? "Received" : "Counted"} {h.receivedAt ? dateTime(h.receivedAt) : ""}
            {h.receivedBy?.name ? ` by ${h.receivedBy.name}` : ""}
            {h.note ? ` · ${h.note}` : ""}
          </p>
        ) : null}
        <ul className="grid gap-1 text-sm">
          {h.collections.map((c) => (
            <li key={c.paymentId} className="flex items-center justify-between gap-3">
              <Link href={`/orders/${c.orderId}`} className="font-mono hover:underline">
                {c.orderNumber}
              </Link>
              <span className="tabular text-muted-foreground">
                {dateTime(c.collectedAt)} · <span className="text-foreground">{rupees(c.amountPaise)}</span>
              </span>
            </li>
          ))}
        </ul>
        {h.status === "PENDING" && onReceive ? (
          <Button className="h-11 sm:h-9 sm:justify-self-end" onClick={() => onReceive(h)}>
            Mark received
          </Button>
        ) : null}
      </CardContent>
    </Card>
  );
}
