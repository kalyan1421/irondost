"use client";

import { Wallet } from "lucide-react";
import { useState } from "react";
import { DUES_INVALIDATE, REASON_MAX, reasonOk } from "@/components/dues-dialogs";
import { Button } from "@/components/ui/button";
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle } from "@/components/ui/dialog";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Textarea } from "@/components/ui/textarea";
import { api, unwrap } from "@/lib/api/client";
import { useApiMutation } from "@/lib/api/mutation";
import type { Order } from "@/lib/api/types";
import { rupees } from "@/lib/format";

/** Out for delivery with money due: finish the delivery anyway, with a reason. The order then shows on the Dues page. */
export function DeliverWithDuesButton({ order }: { order: Order }) {
  const [open, setOpen] = useState(false);
  if (order.status !== "OUT_FOR_DELIVERY" || order.amountDuePaise <= 0) return null;
  return (
    <>
      <Button variant="outline" onClick={() => setOpen(true)}>
        <Wallet /> Deliver with dues
      </Button>
      {open ? <DeliverWithDuesDialog order={order} onClose={() => setOpen(false)} /> : null}
    </>
  );
}

function DeliverWithDuesDialog({ order, onClose }: { order: Order; onClose: () => void }) {
  const [reason, setReason] = useState("");
  const [code, setCode] = useState("");
  const [noCodeReason, setNoCodeReason] = useState("");
  const codeTyped = /^\d{4}$/.test(code);
  const codeOk = codeTyped || (code === "" && reasonOk(noCodeReason));
  const valid = reasonOk(reason) && codeOk;

  const deliver = useApiMutation(
    () =>
      unwrap(
        api.POST("/v1/admin/orders/{id}/deliver-with-dues", {
          params: { path: { id: order.id } },
          body: { reason: reason.trim(), ...(codeTyped ? { code } : { withoutCodeReason: noCodeReason.trim() }) },
        }),
      ),
    {
      invalidate: DUES_INVALIDATE(order.id),
      success: (o) => `Order ${o.orderNumber} delivered with ${rupees(o.amountDuePaise)} due`,
      onSuccess: onClose,
    },
  );

  return (
    <Dialog open onOpenChange={(o) => !o && !deliver.isPending && onClose()}>
      <DialogContent className="sm:max-w-md">
        <DialogHeader>
          <DialogTitle>Deliver with {rupees(order.amountDuePaise)} due?</DialogTitle>
          <DialogDescription>
            The order is marked delivered and the money stays owed. The customer is reminded to pay and cannot book again until it is paid or waived.
          </DialogDescription>
        </DialogHeader>
        <form
          className="grid gap-4"
          onSubmit={(e) => {
            e.preventDefault();
            if (valid && !deliver.isPending) deliver.mutate(undefined);
          }}
        >
          <div className="grid gap-1.5">
            <Label htmlFor="dues-deliver-reason">Why is money still due?</Label>
            <Textarea
              id="dues-deliver-reason"
              rows={2}
              maxLength={REASON_MAX}
              placeholder="e.g. Customer will pay at the shop on Friday"
              value={reason}
              onChange={(e) => setReason(e.target.value)}
            />
            <p className="text-xs text-muted-foreground">3 to 300 characters. It stays on the order and in the audit log.</p>
          </div>
          <div className="grid gap-1.5">
            <Label htmlFor="dues-deliver-code">Customer&apos;s delivery code</Label>
            <Input
              id="dues-deliver-code"
              inputMode="numeric"
              autoComplete="off"
              maxLength={4}
              placeholder="4 digits"
              className="w-32 font-mono tracking-[0.3em]"
              value={code}
              onChange={(e) => setCode(e.target.value.replace(/\D/g, "").slice(0, 4))}
            />
            <p className="text-xs text-muted-foreground">Leave it empty to deliver without the code.</p>
          </div>
          {code === "" ? (
            <div className="grid gap-1.5">
              <Label htmlFor="dues-deliver-nocode">Deliver without code: reason</Label>
              <Textarea
                id="dues-deliver-nocode"
                rows={2}
                maxLength={REASON_MAX}
                placeholder="e.g. Customer could not find the code; confirmed by phone"
                value={noCodeReason}
                onChange={(e) => setNoCodeReason(e.target.value)}
              />
            </div>
          ) : null}
          <DialogFooter>
            <Button type="button" variant="ghost" disabled={deliver.isPending} onClick={onClose}>
              Cancel
            </Button>
            <Button type="submit" disabled={!valid || deliver.isPending}>
              {deliver.isPending ? "Saving…" : "Deliver with dues"}
            </Button>
          </DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  );
}
