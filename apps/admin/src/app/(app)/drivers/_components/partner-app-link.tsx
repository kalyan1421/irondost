"use client";

import { useQuery } from "@tanstack/react-query";
import { Copy, ExternalLink, MessageCircle } from "lucide-react";
import { toast } from "sonner";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Skeleton } from "@/components/ui/skeleton";
import { api, unwrap } from "@/lib/api/client";
import { rupees } from "@/lib/format";
import { cn } from "@/lib/utils";

export const PARTNER_APP_URL = "https://partner.irondost.in";
const SHARE_TEXT = `Sign in to IronDost Partner: ${PARTNER_APP_URL}`;
export const WHATSAPP_SHARE_URL = `https://wa.me/?text=${encodeURIComponent(SHARE_TEXT)}`;

/** Where partners sign in, to copy or send on WhatsApp. */
export function PartnerAppLink() {
  async function copy() {
    try {
      await navigator.clipboard.writeText(PARTNER_APP_URL);
      toast.success("Link copied");
    } catch {
      toast.error("Could not copy. Select the link and copy it instead.");
    }
  }
  return (
    <Card>
      <CardHeader>
        <CardTitle className="text-base">Partner app link</CardTitle>
        <CardDescription>
          Partners open this on their phone and sign in with the mobile number you added here. They can add it to their home screen.
        </CardDescription>
      </CardHeader>
      <CardContent className="flex flex-wrap items-center gap-3">
        <a
          href={PARTNER_APP_URL}
          target="_blank"
          rel="noreferrer"
          className="inline-flex items-center gap-1.5 rounded-md border bg-muted/40 px-3 py-1.5 font-mono text-sm hover:underline"
        >
          {PARTNER_APP_URL.replace("https://", "")} <ExternalLink className="size-3.5 text-muted-foreground" aria-hidden />
        </a>
        <Button variant="outline" onClick={() => void copy()}>
          <Copy /> Copy
        </Button>
        <Button variant="outline" asChild>
          <a href={WHATSAPP_SHARE_URL} target="_blank" rel="noreferrer">
            <MessageCircle /> Send on WhatsApp
          </a>
        </Button>
      </CardContent>
    </Card>
  );
}

/** A partner's day so far: pickups, deliveries and cash collected (IST today). */
export function TodayCell({ driverId, date }: { driverId: string; date: string }) {
  const summary = useQuery({
    queryKey: ["driver-summary", driverId, date],
    queryFn: () => unwrap(api.GET("/v1/admin/drivers/{id}/summary", { params: { path: { id: driverId }, query: { date } } })),
    refetchInterval: 60_000,
  });
  if (summary.isError) return <span className="text-xs text-muted-foreground">Not available</span>;
  if (!summary.data) return <Skeleton className="h-8 w-28" />;
  const s = summary.data;
  const idle = s.pickupsDone === 0 && s.deliveriesDone === 0;
  return (
    <div className={cn("tabular text-sm", idle && "text-muted-foreground")}>
      <div>
        {s.pickupsDone} {s.pickupsDone === 1 ? "pickup" : "pickups"} · {s.deliveriesDone} {s.deliveriesDone === 1 ? "delivery" : "deliveries"}
      </div>
      <div className="text-xs text-muted-foreground">{s.cashCollectedPaise > 0 ? `${rupees(s.cashCollectedPaise)} cash collected` : "No cash collected"}</div>
    </div>
  );
}
