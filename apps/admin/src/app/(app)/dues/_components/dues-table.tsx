"use client";

import { Banknote, Check, ExternalLink, HandCoins, X } from "lucide-react";
import Link from "next/link";
import { useConfirmUpi } from "@/components/dues-dialogs";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from "@/components/ui/table";
import type { AdminDue } from "@/lib/api/types";
import { date, phone, rupees, telHref } from "@/lib/format";
import { cn } from "@/lib/utils";

export type DueAction = { kind: "cash" | "waive" | "reject"; due: AdminDue };

function Reminders({ due }: { due: AdminDue }) {
  return (
    <div className="grid gap-0.5 text-xs">
      <span className={due.remindedAt24 ? "" : "text-muted-foreground"}>24 h: {due.remindedAt24 ? "sent" : "not yet"}</span>
      <span className={due.remindedAt72 ? "" : "text-muted-foreground"}>72 h: {due.remindedAt72 ? "sent" : "not yet"}</span>
    </div>
  );
}

function DueActions({ due, onAction }: { due: AdminDue; onAction: (a: DueAction) => void }) {
  const confirm = useConfirmUpi(due.orderId, due.orderNumber);
  if (due.waived) return <span className="text-xs text-muted-foreground">Waived</span>;
  return (
    <div className="flex flex-wrap justify-end gap-1.5">
      {due.pendingUpi && due.pendingUpiPaymentId ? (
        <>
          <Button size="sm" variant="outline" disabled={confirm.isPending} onClick={() => confirm.mutate(due.pendingUpiPaymentId!)}>
            <Check /> Confirm UPI
          </Button>
          <Button size="sm" variant="outline" disabled={confirm.isPending} onClick={() => onAction({ kind: "reject", due })}>
            <X /> Reject UPI
          </Button>
        </>
      ) : null}
      <Button size="sm" variant="outline" onClick={() => onAction({ kind: "cash", due })}>
        <Banknote /> Record cash
      </Button>
      <Button size="sm" variant="outline" onClick={() => onAction({ kind: "waive", due })}>
        <HandCoins /> Waive
      </Button>
    </div>
  );
}

/** Orders delivered with money still owed, oldest first. */
export function DuesTable({ dues, onAction }: { dues: AdminDue[]; onAction: (a: DueAction) => void }) {
  return (
    <div className="overflow-x-auto rounded-lg border bg-card">
      <Table>
        <TableHeader>
          <TableRow>
            <TableHead>Order</TableHead>
            <TableHead>Customer</TableHead>
            <TableHead className="text-right">Due</TableHead>
            <TableHead>Delivered</TableHead>
            <TableHead className="text-right">Days overdue</TableHead>
            <TableHead>Reminders sent</TableHead>
            <TableHead>
              <span className="sr-only">Actions</span>
            </TableHead>
          </TableRow>
        </TableHeader>
        <TableBody>
          {dues.map((d) => (
            <TableRow key={d.orderId} className={cn(d.waived && "text-muted-foreground")}>
              <TableCell>
                <Link href={`/orders/${d.orderId}`} className="inline-flex items-center gap-1 font-mono hover:underline" aria-label={`Open order ${d.orderNumber}`}>
                  {d.orderNumber} <ExternalLink className="size-3" aria-hidden />
                </Link>
                <div className="mt-1 flex flex-wrap gap-1">
                  {d.pendingUpi ? <Badge variant="outline">UPI waiting for you</Badge> : null}
                  {d.waived ? <Badge variant="secondary">Waived</Badge> : null}
                </div>
              </TableCell>
              <TableCell>
                <div className="font-medium">{d.customer.name ?? "Unnamed customer"}</div>
                {d.customer.phone ? (
                  <a href={telHref(d.customer.phone)} className="tabular text-xs text-muted-foreground hover:text-foreground hover:underline">
                    {phone(d.customer.phone)}
                  </a>
                ) : null}
              </TableCell>
              <TableCell className={cn("tabular text-right font-medium", d.waived && "line-through")}>{rupees(d.duePaise)}</TableCell>
              <TableCell className="whitespace-nowrap">{date(d.deliveredAt)}</TableCell>
              <TableCell className={cn("tabular text-right", d.daysOverdue >= 3 && !d.waived && "font-medium text-destructive")}>{d.daysOverdue}</TableCell>
              <TableCell>
                <Reminders due={d} />
              </TableCell>
              <TableCell>
                <DueActions due={d} onAction={onAction} />
              </TableCell>
            </TableRow>
          ))}
        </TableBody>
      </Table>
    </div>
  );
}
