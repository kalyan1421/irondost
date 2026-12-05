"use client";

import { useState } from "react";
import { Button } from "@/components/ui/button";
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle } from "@/components/ui/dialog";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Textarea } from "@/components/ui/textarea";
import { api, unwrap } from "@/lib/api/client";
import { useApiMutation } from "@/lib/api/mutation";
import type { CashHandover } from "@/lib/api/types";
import { paiseToInput, rupees, toPaise } from "@/lib/format";

const NOTE_MAX = 300;

/**
 * Mark a handover received: the amount counted (prefilled with what the partner handed over) and a note. A different
 * amount marks it disputed, keeps both figures and tells the partner.
 */
export function ReceiveDialog({ handover, onClose }: { handover: CashHandover; onClose: () => void }) {
  const [amount, setAmount] = useState(() => paiseToInput(handover.amountPaise));
  const [note, setNote] = useState("");
  const counted = toPaise(amount);
  const differs = counted !== null && counted !== handover.amountPaise;
  const who = handover.driver.name ?? "the partner";

  const receive = useApiMutation(
    () =>
      unwrap(
        api.POST("/v1/admin/cash-handovers/{id}/receive", {
          params: { path: { id: handover.id } },
          body: { receivedAmountPaise: counted!, ...(note.trim() ? { note: note.trim() } : {}) },
        }),
      ),
    {
      invalidate: [["cash-handovers"]],
      success: (h) =>
        h.status === "RECEIVED"
          ? `Received ${rupees(h.amountPaise)} from ${who}`
          : `Marked disputed: counted ${rupees(h.receivedAmountPaise ?? 0)} of ${rupees(h.amountPaise)}. ${who} has been told.`,
      onSuccess: onClose,
    },
  );

  return (
    <Dialog open onOpenChange={(open) => !open && !receive.isPending && onClose()}>
      <DialogContent>
        <DialogHeader>
          <DialogTitle>Mark {rupees(handover.amountPaise)} received</DialogTitle>
          <DialogDescription>
            {handover.method === "UPI"
              ? `${who} sent this by UPI. Check the shop account for the transfer.`
              : `Count the cash from ${who}.`}{" "}
            If it is a different amount, enter what you counted: the handover is marked disputed and both figures are kept.
          </DialogDescription>
        </DialogHeader>
        <form
          className="grid gap-4"
          onSubmit={(e) => {
            e.preventDefault();
            if (counted !== null && !receive.isPending) receive.mutate(undefined);
          }}
        >
          <div className="grid gap-2">
            <Label htmlFor="received-amount">Amount received (₹)</Label>
            <Input
              id="received-amount"
              inputMode="decimal"
              className="tabular"
              value={amount}
              onChange={(e) => setAmount(e.target.value)}
              aria-invalid={counted === null || undefined}
            />
            {counted === null ? (
              <p className="text-xs text-destructive">Enter an amount in rupees, like 1250 or 1250.50.</p>
            ) : differs ? (
              <p className="text-xs text-amber-700 dark:text-amber-400">
                Handed over {rupees(handover.amountPaise)}, counted {rupees(counted)}: this will be marked disputed.
              </p>
            ) : null}
          </div>
          <div className="grid gap-2">
            <Label htmlFor="received-note">
              Note <span className="font-normal text-muted-foreground">(optional)</span>
            </Label>
            <Textarea
              id="received-note"
              rows={2}
              maxLength={NOTE_MAX}
              placeholder={differs ? "e.g. ₹50 short, partner will bring it tomorrow" : "e.g. Counted at the counter"}
              value={note}
              onChange={(e) => setNote(e.target.value)}
            />
          </div>
          <DialogFooter>
            <Button type="button" variant="ghost" disabled={receive.isPending} onClick={onClose}>
              Cancel
            </Button>
            <Button type="submit" variant={differs ? "destructive" : "default"} disabled={counted === null || receive.isPending}>
              {receive.isPending ? "Saving…" : differs ? "Mark disputed" : "Mark received"}
            </Button>
          </DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  );
}
