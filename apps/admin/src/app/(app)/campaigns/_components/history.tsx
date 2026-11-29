"use client";

import { useQuery } from "@tanstack/react-query";
import { ImageIcon, Link2, Megaphone } from "lucide-react";
import { ConfirmDialog } from "@/components/confirm-dialog";
import { EmptyState, ErrorState, TableSkeleton } from "@/components/page";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from "@/components/ui/table";
import { api, unwrap } from "@/lib/api/client";
import { useApiMutation } from "@/lib/api/mutation";
import type { Campaign, CampaignStatus } from "@/lib/api/types";
import { dateTime } from "@/lib/format";
import { audienceSummary } from "./audience";

const STATUS: Record<CampaignStatus, { label: string; variant: "default" | "secondary" | "destructive" | "outline" }> = {
  SCHEDULED: { label: "Scheduled", variant: "outline" },
  SENDING: { label: "Sending…", variant: "secondary" },
  SENT: { label: "Sent", variant: "default" },
  FAILED: { label: "Stopped", variant: "destructive" },
  CANCELLED: { label: "Cancelled", variant: "outline" },
};

const FAST_POLL_MS = 5000;
const DUE_SOON_MS = 5 * 60_000;

/**
 * Every 5 s while something is going out or is due within 5 minutes. A campaign scheduled further ahead only gets
 * one check when it enters that window, so a page left open does not poll for days.
 */
export function pollInterval(campaigns: Campaign[] | undefined, now = Date.now()): number | false {
  if (!campaigns) return false;
  if (campaigns.some((c) => c.status === "SENDING")) return FAST_POLL_MS;
  const due = campaigns
    .filter((c) => c.status === "SCHEDULED" && c.scheduledAt)
    .map((c) => Date.parse(c.scheduledAt!) - now);
  if (due.length === 0) return false;
  const soonest = Math.min(...due);
  if (soonest <= DUE_SOON_MS) return FAST_POLL_MS;
  // setTimeout tops out near 24.8 days; checking again daily is plenty.
  return Math.min(soonest - DUE_SOON_MS, 24 * 60 * 60_000);
}

export function CampaignHistory() {
  const campaigns = useQuery({
    queryKey: ["campaigns"],
    queryFn: () => unwrap(api.GET("/v1/admin/campaigns")),
    refetchInterval: (q) => pollInterval(q.state.data),
  });

  return (
    <Card>
      <CardHeader>
        <CardTitle>Sent and scheduled</CardTitle>
      </CardHeader>
      <CardContent>
        {campaigns.isError ? (
          <ErrorState error={campaigns.error} onRetry={() => void campaigns.refetch()} />
        ) : !campaigns.data ? (
          <TableSkeleton rows={4} />
        ) : campaigns.data.length === 0 ? (
          <EmptyState icon={Megaphone} title="Nothing sent yet" description="Notifications you send or schedule appear here, with how many customers they reached." />
        ) : (
          <div className="overflow-x-auto">
            <Table>
              <TableHeader>
                <TableRow>
                  <TableHead>Notification</TableHead>
                  <TableHead>Audience</TableHead>
                  <TableHead>Status</TableHead>
                  <TableHead>When</TableHead>
                  <TableHead className="text-right">Customers</TableHead>
                  <TableHead className="text-right">Pushed</TableHead>
                  <TableHead className="text-right">No app / refused</TableHead>
                  <TableHead />
                </TableRow>
              </TableHeader>
              <TableBody>
                {campaigns.data.map((c) => (
                  <Row key={c.id} campaign={c} />
                ))}
              </TableBody>
            </Table>
          </div>
        )}
      </CardContent>
    </Card>
  );
}

function Row({ campaign: c }: { campaign: Campaign }) {
  const cancel = useApiMutation(() => unwrap(api.POST("/v1/admin/campaigns/{id}/cancel", { params: { path: { id: c.id } } })), {
    invalidate: [["campaigns"]],
    success: "Cancelled. It won't be sent.",
  });
  const status = STATUS[c.status];
  return (
    <TableRow>
      <TableCell className="max-w-80">
        <div className="truncate font-medium">{c.title}</div>
        <div className="truncate text-xs text-muted-foreground">{c.body}</div>
        <div className="mt-1 flex gap-3 text-xs text-muted-foreground">
          {c.imageUrl ? (
            <span className="flex items-center gap-1">
              <ImageIcon className="size-3" aria-hidden /> Image
            </span>
          ) : null}
          {c.link ? (
            <span className="flex min-w-0 items-center gap-1">
              <Link2 className="size-3 shrink-0" aria-hidden /> <span className="truncate">{c.link}</span>
            </span>
          ) : null}
        </div>
        {c.error ? <div className="mt-1 text-xs text-destructive">{c.error}</div> : null}
      </TableCell>
      <TableCell className="whitespace-nowrap text-sm">{audienceSummary(c)}</TableCell>
      <TableCell>
        <Badge variant={status.variant}>{status.label}</Badge>
      </TableCell>
      <TableCell className="whitespace-nowrap text-sm">
        {dateTime(c.sentAt ?? c.scheduledAt)}
        {c.createdByName ? <div className="text-xs text-muted-foreground">by {c.createdByName}</div> : null}
      </TableCell>
      <TableCell className="tabular text-right">{c.status === "SCHEDULED" ? "–" : c.recipientCount}</TableCell>
      <TableCell className="tabular text-right">{c.status === "SCHEDULED" ? "–" : c.deliveredCount}</TableCell>
      <TableCell className="tabular text-right text-muted-foreground">{c.status === "SCHEDULED" ? "–" : `${c.noDeviceCount} / ${c.failedCount}`}</TableCell>
      <TableCell className="text-right">
        {c.status === "SCHEDULED" ? (
          <ConfirmDialog
            destructive
            title="Cancel this scheduled notification?"
            confirmLabel="Cancel notification"
            cancelLabel="Keep it"
            description={`“${c.title}” won't be sent. You can create it again later.`}
            trigger={
              <Button size="sm" variant="ghost">
                Cancel
              </Button>
            }
            onConfirm={() => cancel.mutateAsync(undefined)}
          />
        ) : null}
      </TableCell>
    </TableRow>
  );
}
