"use client";

import { Banknote, Check, X } from "lucide-react";
import { useState } from "react";
import { RejectUpiDialog, useConfirmUpi } from "@/components/dues-dialogs";
import { RecordCashDialog } from "@/components/record-cash-dialog";
import { PaymentBadge } from "@/components/status";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Card, CardAction, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import type { Order, Payment } from "@/lib/api/types";
import { date, dateTime, rupees } from "@/lib/format";
import { RefundButton, RefundList, useOrderPayments } from "./refunds";

const DUE_STATE_LABEL = {
  NONE: null,
  PAY_AT_DELIVERY: "Pay at delivery",
  DUE_AFTER_DELIVERY: "Due after delivery",
} as const;

const PROVIDER_LABEL: Record<Payment["provider"], string> = { CASH: "Cash", RAZORPAY: "Razorpay", UPI_SHOP: "UPI to the shop QR" };

/** One payment line. A shop-QR UPI payment shows its reference and, while staff have not decided, the confirm and reject buttons. */
function PaymentRow({ order, payment: p, onReject }: { order: Order; payment: Payment; onReject: (p: Payment) => void }) {
  const confirm = useConfirmUpi(order.id, order.orderNumber);
  const pending = p.provider === "UPI_SHOP" && p.status === "CREATED";
  const rejected = p.provider === "UPI_SHOP" && p.status === "FAILED";
  return (
    <li className="grid gap-2 text-sm">
      <div className="flex items-center justify-between gap-3">
        <span>
          <span className="flex flex-wrap items-center gap-x-2 gap-y-1">
            {PROVIDER_LABEL[p.provider]}
            {pending ? <Badge variant="outline">Waiting for you to confirm</Badge> : null}
            {rejected ? <Badge variant="destructive">Rejected</Badge> : null}
          </span>
          <span className="block text-xs text-muted-foreground">
            {dateTime(p.createdAt)}
            {p.razorpayPaymentId ? ` · ${p.razorpayPaymentId}` : ""}
            {p.reference ? ` · Ref ${p.reference}` : ""}
          </span>
        </span>
        <span className={rejected ? "tabular font-medium text-muted-foreground line-through" : "tabular font-medium"}>{rupees(p.amountPaise)}</span>
      </div>
      {rejected && p.rejectedReason ? <p className="text-xs text-destructive">Rejected: {p.rejectedReason}</p> : null}
      {pending ? (
        <div className="flex flex-wrap items-center justify-end gap-2">
          <p className="mr-auto text-xs text-muted-foreground">The partner says the customer paid the shop QR. Check the shop account first.</p>
          <Button size="sm" variant="outline" disabled={confirm.isPending} onClick={() => confirm.mutate(p.id)}>
            <Check /> Confirm UPI
          </Button>
          <Button size="sm" variant="outline" disabled={confirm.isPending} onClick={() => onReject(p)}>
            <X /> Reject UPI
          </Button>
        </div>
      ) : null}
    </li>
  );
}

export function PaymentsCard({ order }: { order: Order }) {
  const payments = useOrderPayments(order.id);
  const [recording, setRecording] = useState(false);
  const [rejecting, setRejecting] = useState<Payment | null>(null);
  // Failed card attempts are not money received; shop-QR UPI rows stay (waiting or rejected) because staff decide them.
  const listed = (payments.data ?? []).filter((p) => p.status === "CAPTURED" || p.status === "REFUNDED" || p.provider === "UPI_SHOP");
  const dueLabel = DUE_STATE_LABEL[order.dueState];
  const refunds = order.refunds ?? [];
  const canRecordCash = order.amountDuePaise > 0 && order.status !== "CANCELLED" && !order.duesWaivedAt;
  // Cancelled orders get the refund banner instead.
  const overpaidBy = order.status === "CANCELLED" ? 0 : order.paidPaise - order.refundedPaise - order.totalPaise;

  return (
    <Card>
      <CardHeader>
        <CardTitle className="text-base">Payment</CardTitle>
        {canRecordCash || (order.refundablePaise ?? 0) > 0 ? (
          <CardAction className="flex flex-wrap justify-end gap-2">
            <RefundButton order={order} />
            {canRecordCash ? (
              <Button size="sm" variant="outline" onClick={() => setRecording(true)}>
                <Banknote /> Record cash
              </Button>
            ) : null}
          </CardAction>
        ) : null}
      </CardHeader>
      <CardContent className="grid gap-4">
        <dl className="grid grid-cols-3 gap-3">
          <div>
            <dt className="text-xs text-muted-foreground">Method</dt>
            <dd className="text-sm font-medium">{order.paymentMethod === "COD" ? "Cash on delivery" : "Online"}</dd>
          </div>
          <div>
            <dt className="text-xs text-muted-foreground">Paid</dt>
            <dd className="tabular text-sm font-medium">{rupees(order.paidPaise)}</dd>
          </div>
          <div>
            <dt className="text-xs text-muted-foreground">Due</dt>
            <dd className="tabular text-sm font-medium">{rupees(order.amountDuePaise)}</dd>
          </div>
          {order.refundedPaise > 0 || refunds.length > 0 ? (
            <div>
              <dt className="text-xs text-muted-foreground">Refunded</dt>
              <dd className="tabular text-sm font-medium">{rupees(order.refundedPaise)}</dd>
            </div>
          ) : null}
        </dl>
        <div className="flex items-center gap-2 text-sm">
          Status: <PaymentBadge status={order.paymentStatus} />
          {dueLabel ? <Badge variant={order.dueState === "DUE_AFTER_DELIVERY" ? "destructive" : "outline"}>{dueLabel}</Badge> : null}
          {overpaidBy > 0 ? (
            <span className="text-xs text-amber-700 dark:text-amber-300">Overpaid by {rupees(overpaidBy)}: refund due</span>
          ) : null}
        </div>
        {order.travelChargeKept && order.deliveryFeePaise > 0 ? (
          <p className="tabular text-xs text-muted-foreground">
            Travel charge kept: {rupees(Math.min(order.deliveryFeePaise, order.paidPaise))} stays with us because the partner had already travelled.
          </p>
        ) : null}
        {order.duesWaivedAt ? (
          <p className="text-xs text-muted-foreground">
            Dues waived {date(order.duesWaivedAt)}
            {order.duesWaivedReason ? `: “${order.duesWaivedReason}”` : ""}
          </p>
        ) : null}
        {listed.length > 0 ? (
          <ul className="grid gap-3 border-t pt-3">
            {listed.map((p) => (
              <PaymentRow key={p.id} order={order} payment={p} onReject={setRejecting} />
            ))}
          </ul>
        ) : null}
        {refunds.length > 0 ? <RefundList refunds={refunds} /> : null}
      </CardContent>
      {recording ? <RecordCashDialog orderId={order.id} orderNumber={order.orderNumber} duePaise={order.amountDuePaise} onClose={() => setRecording(false)} /> : null}
      {rejecting ? <RejectUpiDialog orderId={order.id} orderNumber={order.orderNumber} paymentId={rejecting.id} onClose={() => setRejecting(null)} /> : null}
    </Card>
  );
}
