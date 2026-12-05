"use client";

import { Ban } from "lucide-react";
import { useState } from "react";
import { ConfirmDialog } from "@/components/confirm-dialog";
import { Button } from "@/components/ui/button";
import { Checkbox } from "@/components/ui/checkbox";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { RadioGroup, RadioGroupItem } from "@/components/ui/radio-group";
import { Textarea } from "@/components/ui/textarea";
import { api, unwrap } from "@/lib/api/client";
import { useApiMutation } from "@/lib/api/mutation";
import type { Order, OrderStatus } from "@/lib/api/types";
import { rupees } from "@/lib/format";
import { ACTION_LABEL } from "@/lib/order-status";
import { DeliverWithDuesButton } from "./deliver-with-dues";

/** Statuses an admin moves an order *forward* to from the header. Assignment lives in the partners card. */
const FORWARD: OrderStatus[] = ["PICKED_UP", "PROCESSING", "READY_FOR_DELIVERY", "OUT_FOR_DELIVERY", "DELIVERED"];

export function useChangeStatus(order: Order) {
  return useApiMutation(
    (vars: { status: OrderStatus; note?: string; collectedCash?: boolean; keepTravelCharge?: boolean; code?: string; reason?: string }) =>
      unwrap(api.POST("/v1/admin/orders/{id}/status", { params: { path: { id: order.id } }, body: vars })),
    {
      invalidate: [["order", order.id], ["orders"], ["dashboard"]],
      success: (o) => `Order ${o.orderNumber} updated`,
    },
  );
}

export function OrderActions({ order }: { order: Order }) {
  const change = useChangeStatus(order);
  const [reason, setReason] = useState("");
  // Only when the partner had already travelled: the travel charge stays with us instead of going back with the refund.
  const [keepTravel, setKeepTravel] = useState(false);
  // Cash on delivery is normally collected at the door; an online order with a balance is not.
  const [collected, setCollected] = useState<boolean | null>(null);
  // Delivered: the customer's 4-digit code, or a reason when they cannot give it.
  const [code, setCode] = useState("");
  const [noCodeReason, setNoCodeReason] = useState("");
  const codeTyped = /^\d{4}$/.test(code);
  const deliverReady = codeTyped || (code === "" && noCodeReason.trim().length >= 3);

  // READY_FOR_DELIVERY is only a forward step when coming from the workshop.
  const forward = order.allowedNextStatuses.filter(
    (s) => FORWARD.includes(s) && !(s === "READY_FOR_DELIVERY" && order.status !== "PROCESSING"),
  );
  const canCancel = order.allowedNextStatuses.includes("CANCELLED");
  const due = order.amountDuePaise;
  const travelCharge = order.deliveryFeePaise;

  return (
    <>
      {canCancel ? (
        <ConfirmDialog
          destructive
          title={`Cancel order ${order.orderNumber}?`}
          confirmLabel="Cancel order"
          cancelLabel="Keep order"
          onOpen={() => setKeepTravel(false)}
          description={
            <span className="grid gap-3">
              <span>The customer and any assigned partner are notified. This cannot be undone.</span>
              <span className="grid gap-1.5 text-foreground">
                <Label htmlFor="cancel-reason">Reason</Label>
                <Textarea
                  id="cancel-reason"
                  placeholder="e.g. Customer called to cancel"
                  value={reason}
                  onChange={(e) => setReason(e.target.value)}
                />
              </span>
              {travelCharge > 0 ? (
                <span className="grid gap-1 text-foreground">
                  <span className="flex items-center gap-2">
                    <Checkbox id="cancel-keep-travel" checked={keepTravel} onCheckedChange={(v) => setKeepTravel(v === true)} />
                    <Label htmlFor="cancel-keep-travel" className="font-normal">Partner already travelled: keep the travel charge</Label>
                  </span>
                  <span className="pl-6 text-xs text-muted-foreground">
                    {keepTravel
                      ? `${rupees(travelCharge)} stays with us and is left out of the refund. The customer is told why.`
                      : `Leave this off to refund everything paid, the ${rupees(travelCharge)} travel charge included.`}
                  </span>
                </span>
              ) : null}
            </span>
          }
          trigger={
            <Button variant="outline">
              <Ban /> Cancel
            </Button>
          }
          onConfirm={() =>
            change.mutateAsync({
              status: "CANCELLED",
              note: reason.trim() || undefined,
              ...(travelCharge > 0 && keepTravel ? { keepTravelCharge: true } : {}),
            })
          }
        />
      ) : null}
      <DeliverWithDuesButton order={order} />
      {forward.map((s) =>
        s === "DELIVERED" ? (
          <ConfirmDialog
            key={s}
            title="Mark as delivered?"
            confirmLabel="Mark delivered"
            cancelLabel="Don't mark delivered"
            onOpen={() => {
              setCollected(null);
              setCode("");
              setNoCodeReason("");
            }}
            confirmDisabled={(due > 0 && collected === null) || !deliverReady}
            description={
              <span className="grid gap-3">
                <DeliveryCodeFields
                  order={order}
                  code={code}
                  onCode={setCode}
                  reason={noCodeReason}
                  onReason={setNoCodeReason}
                />
              {due > 0 ? (
                <span className="grid gap-3">
                  <span>{rupees(due)} is still unpaid.</span>
                  {/* asChild: the dialog description is a <p>, so the group must be a span, not Radix's default div. */}
                  <RadioGroup
                    asChild
                    aria-label="Was the balance collected?"
                    value={collected === null ? "" : collected ? "collected" : "not-collected"}
                    onValueChange={(v) => setCollected(v === "collected")}
                  >
                    <span className="grid gap-3 text-foreground">
                      <Label htmlFor="cash-collected" className="font-normal"><RadioGroupItem id="cash-collected" value="collected" /> Cash collected: record {rupees(due)} as paid.</Label>
                      <Label htmlFor="cash-not-collected" className="font-normal"><RadioGroupItem id="cash-not-collected" value="not-collected" /> Not collected: keep {rupees(due)} unpaid.</Label>
                    </span>
                  </RadioGroup>
                  <span>Choose what happened at the door. Record any later payment in the Payments panel.</span>
                </span>
              ) : (
                <span>The customer will be told their clothes have arrived.</span>
              )}
              </span>
            }
            trigger={<Button>{ACTION_LABEL[s]}</Button>}
            onConfirm={() =>
              change.mutateAsync({
                status: s,
                ...(due > 0 && collected ? { collectedCash: true } : {}),
                ...(codeTyped ? { code } : { reason: noCodeReason.trim() }),
              })
            }
          />
        ) : (
          <Button key={s} disabled={change.isPending} onClick={() => change.mutate({ status: s })}>
            {ACTION_LABEL[s] ?? s}
          </Button>
        ),
      )}
    </>
  );
}

/**
 * In the Mark delivered dialog: the customer's 4-digit delivery code, or, when they cannot give it (or the partner
 * locked it with wrong tries), a reason that stays on the order.
 */
function DeliveryCodeFields({
  order,
  code,
  onCode,
  reason,
  onReason,
}: {
  order: Order;
  code: string;
  onCode: (v: string) => void;
  reason: string;
  onReason: (v: string) => void;
}) {
  const withoutCode = code === "";
  return (
    <span className="grid gap-3 text-foreground">
      {order.deliveryCodeLocked ? (
        <span className="text-sm text-muted-foreground">
          The partner typed 5 wrong codes, so the code is locked for them. Finish it here.
        </span>
      ) : null}
      <span className="grid gap-1.5">
        <Label htmlFor="deliver-code">Customer&apos;s delivery code</Label>
        <Input
          id="deliver-code"
          inputMode="numeric"
          autoComplete="off"
          maxLength={4}
          placeholder="4 digits"
          className="w-32 font-mono tracking-[0.3em]"
          value={code}
          onChange={(e) => onCode(e.target.value.replace(/\D/g, "").slice(0, 4))}
          aria-describedby="deliver-code-hint"
        />
        <span id="deliver-code-hint" className="text-xs text-muted-foreground">
          Ask the customer for the code in their app. Leave it empty to mark delivered without the code.
        </span>
      </span>
      {withoutCode ? (
        <span className="grid gap-1.5">
          <Label htmlFor="deliver-reason">Mark delivered without code: reason</Label>
          <Textarea
            id="deliver-reason"
            placeholder="e.g. Customer could not find the code; confirmed by phone"
            value={reason}
            maxLength={300}
            onChange={(e) => onReason(e.target.value)}
          />
          <span className="text-xs text-muted-foreground">Needed without the code (at least 3 characters). It stays on the order and in the audit log.</span>
        </span>
      ) : null}
    </span>
  );
}
