"use client";

import { useState } from "react";
import { Button } from "@/components/ui/button";
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle } from "@/components/ui/dialog";
import { Label } from "@/components/ui/label";
import { Textarea } from "@/components/ui/textarea";
import { api, unwrap } from "@/lib/api/client";
import { useApiMutation } from "@/lib/api/mutation";
import { rupees } from "@/lib/format";

export const REASON_MIN = 3;
export const REASON_MAX = 300;

/** Everything that changes when money moves on an order or a due is decided. */
export const DUES_INVALIDATE = (orderId: string) => [["order", orderId], ["orders"], ["dashboard"], ["ledger"], ["dues"], ["cash-handovers"], ["drivers"]];

/** A reason the API accepts: 3 to 300 characters once trimmed. */
export const reasonOk = (reason: string) => reason.trim().length >= REASON_MIN && reason.trim().length <= REASON_MAX;

/** Asks for a reason (3 to 300 characters) and runs `onSubmit` with it. Shared by waive and reject. */
function ReasonDialog({
  title,
  description,
  label,
  placeholder,
  submitLabel,
  destructive,
  pending,
  onSubmit,
  onClose,
}: {
  title: string;
  description: React.ReactNode;
  label: string;
  placeholder: string;
  submitLabel: string;
  destructive?: boolean;
  pending: boolean;
  onSubmit: (reason: string) => void;
  onClose: () => void;
}) {
  const [reason, setReason] = useState("");
  const valid = reasonOk(reason);
  return (
    <Dialog open onOpenChange={(open) => !open && !pending && onClose()}>
      <DialogContent className="sm:max-w-md">
        <DialogHeader>
          <DialogTitle>{title}</DialogTitle>
          <DialogDescription>{description}</DialogDescription>
        </DialogHeader>
        <form
          className="grid gap-4"
          onSubmit={(e) => {
            e.preventDefault();
            if (valid && !pending) onSubmit(reason.trim());
          }}
        >
          <div className="grid gap-1.5">
            <Label htmlFor="dues-reason">{label}</Label>
            <Textarea id="dues-reason" rows={3} maxLength={REASON_MAX} placeholder={placeholder} value={reason} onChange={(e) => setReason(e.target.value)} />
            <p className="text-xs text-muted-foreground">
              {REASON_MIN} to {REASON_MAX} characters. It stays on the order and in the audit log.
            </p>
          </div>
          <DialogFooter>
            <Button type="button" variant="ghost" disabled={pending} onClick={onClose}>
              Cancel
            </Button>
            <Button type="submit" variant={destructive ? "destructive" : "default"} disabled={!valid || pending}>
              {pending ? "Saving…" : submitLabel}
            </Button>
          </DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  );
}

/** Let go of the money still due on a delivered order. The customer can book again. */
export function WaiveDialog({ orderId, orderNumber, duePaise, onClose }: { orderId: string; orderNumber: string; duePaise: number; onClose: () => void }) {
  const waive = useApiMutation(
    (reason: string) => unwrap(api.POST("/v1/admin/orders/{id}/dues/waive", { params: { path: { id: orderId } }, body: { reason } })),
    { invalidate: DUES_INVALIDATE(orderId), success: `Waived ${rupees(duePaise)} on ${orderNumber}`, onSuccess: onClose },
  );
  return (
    <ReasonDialog
      title={`Waive ${rupees(duePaise)} on ${orderNumber}?`}
      description="The customer no longer owes this money and can book again. You cannot undo it."
      label="Reason for waiving"
      placeholder="e.g. Paid the shop by phone transfer, confirmed on call"
      submitLabel="Waive dues"
      destructive
      pending={waive.isPending}
      onSubmit={(reason) => waive.mutate(reason)}
      onClose={onClose}
    />
  );
}

/** The partner said the customer paid the shop QR, and the money never arrived. */
export function RejectUpiDialog({ orderId, orderNumber, paymentId, onClose }: { orderId: string; orderNumber: string; paymentId: string; onClose: () => void }) {
  const reject = useApiMutation(
    (reason: string) => unwrap(api.POST("/v1/admin/payments/{id}/reject-upi", { params: { path: { id: paymentId } }, body: { reason } })),
    { invalidate: DUES_INVALIDATE(orderId), success: `UPI payment on ${orderNumber} rejected. The order stays in dues.`, onSuccess: onClose },
  );
  return (
    <ReasonDialog
      title={`Reject the UPI payment on ${orderNumber}?`}
      description="Use this when the money did not arrive in the shop account. The order stays in dues and the partner is not credited."
      label="Reason for rejecting"
      placeholder="e.g. Nothing arrived in the shop account"
      submitLabel="Reject payment"
      destructive
      pending={reject.isPending}
      onSubmit={(reason) => reject.mutate(reason)}
      onClose={onClose}
    />
  );
}

/** The money arrived in the shop account: count it as paid. */
export function useConfirmUpi(orderId: string, orderNumber: string) {
  return useApiMutation(
    (paymentId: string) => unwrap(api.POST("/v1/admin/payments/{id}/confirm-upi", { params: { path: { id: paymentId } } })),
    { invalidate: DUES_INVALIDATE(orderId), success: (p) => `Confirmed ${rupees(p.amountPaise)} UPI on ${orderNumber}` },
  );
}
