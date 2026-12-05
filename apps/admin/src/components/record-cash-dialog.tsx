"use client";

import { useState } from "react";
import { DUES_INVALIDATE } from "@/components/dues-dialogs";
import { Button } from "@/components/ui/button";
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle } from "@/components/ui/dialog";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { api, unwrap } from "@/lib/api/client";
import { useApiMutation } from "@/lib/api/mutation";
import { paiseToInput, rupees, toPaise } from "@/lib/format";

/** Staff took cash for an order (at the shop or from a partner): record it. Used on the order page and the Dues page. */
export function RecordCashDialog({ orderId, orderNumber, duePaise, onClose }: { orderId: string; orderNumber: string; duePaise: number; onClose: () => void }) {
  const [amount, setAmount] = useState(paiseToInput(duePaise));
  const paise = toPaise(amount);
  const valid = paise !== null && paise > 0 && paise <= duePaise;

  const record = useApiMutation(
    (amountPaise: number) => unwrap(api.POST("/v1/admin/orders/{id}/payments/cash", { params: { path: { id: orderId } }, body: { amountPaise } })),
    { invalidate: DUES_INVALIDATE(orderId), success: "Cash payment recorded", onSuccess: onClose },
  );

  return (
    <Dialog open onOpenChange={(o) => !o && onClose()}>
      <DialogContent className="sm:max-w-sm">
        <DialogHeader>
          <DialogTitle>Record cash payment</DialogTitle>
          <DialogDescription>
            {orderNumber} · {rupees(duePaise)} due
          </DialogDescription>
        </DialogHeader>
        <div className="grid gap-1.5">
          <Label htmlFor="cash-amount">Amount received (₹)</Label>
          <Input id="cash-amount" inputMode="decimal" value={amount} onChange={(e) => setAmount(e.target.value)} autoFocus />
          {amount && !valid ? <p className="text-xs text-destructive">Enter an amount up to {rupees(duePaise)}.</p> : null}
        </div>
        <DialogFooter>
          <Button variant="ghost" onClick={onClose}>
            Close
          </Button>
          <Button disabled={!valid || record.isPending} onClick={() => paise && record.mutate(paise)}>
            Record {paise && valid ? rupees(paise) : "payment"}
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}
