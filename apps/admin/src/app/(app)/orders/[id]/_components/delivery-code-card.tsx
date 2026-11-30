"use client";

import { KeyRound, Lock } from "lucide-react";
import { Badge } from "@/components/ui/badge";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import type { Order } from "@/lib/api/types";

/**
 * The customer's 4-digit delivery code. The partner types it in to mark the order delivered; 5 wrong tries lock it, and
 * staff then mark it delivered here, with the code or a reason (Mark delivered).
 */
export function DeliveryCodeCard({ order }: { order: Order }) {
  if (order.status === "CANCELLED" || (!order.deliveryCode && !order.deliveredWithoutCodeReason)) return null;
  const delivered = order.status === "DELIVERED";
  return (
    <Card>
      <CardHeader>
        <CardTitle className="flex items-center gap-2 text-base">
          <KeyRound className="size-4 text-muted-foreground" aria-hidden /> Delivery code
          {order.deliveryCodeLocked && !delivered ? (
            <Badge variant="destructive" className="gap-1">
              <Lock className="size-3" aria-hidden /> Locked
            </Badge>
          ) : null}
        </CardTitle>
        <CardDescription>
          {delivered
            ? order.deliveredWithoutCodeReason
              ? "Marked delivered without the code."
              : "Delivered with the code."
            : "The customer sees it in the app once the order is ready, and in the Out for delivery message. The partner types it in at the door."}
        </CardDescription>
      </CardHeader>
      <CardContent className="grid gap-2">
        {order.deliveryCode ? (
          <div className="font-mono text-3xl font-semibold tracking-[0.3em] tabular" aria-label={`Delivery code ${order.deliveryCode.split("").join(" ")}`}>
            {order.deliveryCode}
          </div>
        ) : null}
        {order.deliveryCodeLocked && !delivered ? (
          <p className="text-sm text-muted-foreground">
            The partner typed 5 wrong codes. Check with the customer, then use Mark delivered: type the code, or give a reason to deliver without it.
          </p>
        ) : null}
        {order.deliveredWithoutCodeReason ? (
          <p className="text-sm">
            <span className="text-muted-foreground">Reason: </span>
            {order.deliveredWithoutCodeReason}
          </p>
        ) : null}
      </CardContent>
    </Card>
  );
}
