"use client";

import { keepPreviousData, useQuery } from "@tanstack/react-query";
import { Ban, Gift } from "lucide-react";
import Link from "next/link";
import { usePathname, useRouter, useSearchParams } from "next/navigation";
import { Suspense } from "react";
import { ConfirmDialog } from "@/components/confirm-dialog";
import { EmptyState, ErrorState, PageBody, PageHeader, Pager, TableSkeleton } from "@/components/page";
import { StatusBadge } from "@/components/status";
import { Button } from "@/components/ui/button";
import { Label } from "@/components/ui/label";
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from "@/components/ui/select";
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from "@/components/ui/table";
import { api, unwrap } from "@/lib/api/client";
import { useApiMutation } from "@/lib/api/mutation";
import type { AdminReferral, ReferralStatus } from "@/lib/api/types";
import { dateTime, phone, rupees } from "@/lib/format";
import { cn } from "@/lib/utils";

const PAGE_SIZE = 25;

const STATUS: Record<ReferralStatus, { label: string; hint: string; className: string }> = {
  PENDING: { label: "Pending", hint: "Friend's first order not delivered yet", className: "bg-amber-100 text-amber-900 ring-amber-600/20 dark:bg-amber-400/10 dark:text-amber-300 dark:ring-amber-400/20" },
  QUALIFIED: { label: "Qualified", hint: "Delivered; reward being issued", className: "bg-sky-100 text-sky-900 ring-sky-600/20 dark:bg-sky-400/10 dark:text-sky-300 dark:ring-sky-400/20" },
  REWARDED: { label: "Rewarded", hint: "Referrer has a ₹50 code", className: "bg-emerald-100 text-emerald-900 ring-emerald-600/20 dark:bg-emerald-400/10 dark:text-emerald-300 dark:ring-emerald-400/20" },
  VOID: { label: "Void", hint: "No reward", className: "bg-muted text-muted-foreground ring-border" },
};

function ReferralChip({ status }: { status: ReferralStatus }) {
  return (
    <span className={cn("inline-flex items-center whitespace-nowrap rounded-full px-2 py-0.5 text-xs font-medium ring-1 ring-inset", STATUS[status].className)}>
      {STATUS[status].label}
    </span>
  );
}

function Person({ person }: { person: AdminReferral["referrer"] }) {
  return (
    <div className="min-w-36">
      <Link href={`/customers/${person.id}`} className="font-medium hover:underline">
        {person.name ?? "Unnamed customer"}
      </Link>
      <div className="tabular text-xs text-muted-foreground">{phone(person.phone)}</div>
    </div>
  );
}

function Referrals() {
  const params = useSearchParams();
  const router = useRouter();
  const path = usePathname();
  const status = (params.get("status") ?? "all") as ReferralStatus | "all";
  const page = Number(params.get("page") ?? 1) || 1;

  function change(values: Record<string, string | null>) {
    const next = new URLSearchParams(params.toString());
    for (const [key, value] of Object.entries(values)) {
      if (value === null || value === "" || value === "all") next.delete(key);
      else next.set(key, value);
    }
    if (!("page" in values)) next.delete("page");
    router.replace(`${path}?${next}`, { scroll: false });
  }

  const query = { page, pageSize: PAGE_SIZE, ...(status !== "all" ? { status } : {}) };
  const referrals = useQuery({
    queryKey: ["referrals", query],
    queryFn: () => unwrap(api.GET("/v1/admin/referrals", { params: { query } })),
    placeholderData: keepPreviousData,
  });

  return (
    <>
      <PageHeader
        title="Referrals"
        description="Friends who joined with a customer's code. The friend gets ₹50 off their first order; the referrer gets a ₹50 code once it is delivered."
      />
      <PageBody className="gap-4">
        <div className="flex flex-wrap items-end gap-3">
          <div className="grid gap-1">
            <Label htmlFor="referral-status">Status</Label>
            <Select value={status} onValueChange={(v) => change({ status: v })}>
              <SelectTrigger id="referral-status" className="w-56">
                <SelectValue />
              </SelectTrigger>
              <SelectContent>
                <SelectItem value="all">All referrals</SelectItem>
                {(Object.keys(STATUS) as ReferralStatus[]).map((s) => (
                  <SelectItem key={s} value={s}>
                    {STATUS[s].label}: {STATUS[s].hint.toLowerCase()}
                  </SelectItem>
                ))}
              </SelectContent>
            </Select>
          </div>
        </div>
        {referrals.isError ? (
          <ErrorState error={referrals.error} onRetry={() => void referrals.refetch()} />
        ) : !referrals.data ? (
          <TableSkeleton />
        ) : referrals.data.items.length === 0 ? (
          <EmptyState
            icon={Gift}
            title={status === "all" ? "No referrals yet" : "No referrals with this status"}
            description="When a friend places their first order with a customer's code, it appears here."
          />
        ) : (
          <div className="rounded-lg border bg-card">
            <Table>
              <TableHeader>
                <TableRow>
                  <TableHead>Referrer</TableHead>
                  <TableHead>Friend</TableHead>
                  <TableHead>Code</TableHead>
                  <TableHead>First order</TableHead>
                  <TableHead>Status</TableHead>
                  <TableHead>Reward code</TableHead>
                  <TableHead>Joined</TableHead>
                  <TableHead className="text-right">
                    <span className="sr-only">Actions</span>
                  </TableHead>
                </TableRow>
              </TableHeader>
              <TableBody>
                {referrals.data.items.map((r) => (
                  <ReferralRow key={r.id} referral={r} />
                ))}
              </TableBody>
            </Table>
          </div>
        )}
        {referrals.data ? (
          <Pager page={page} pageSize={referrals.data.pageSize} total={referrals.data.total} onPage={(p) => change({ page: String(p) })} />
        ) : null}
      </PageBody>
    </>
  );
}

function ReferralRow({ referral: r }: { referral: AdminReferral }) {
  const voidIt = useApiMutation(
    () => unwrap(api.POST("/v1/admin/referrals/{id}/void", { params: { path: { id: r.id } } })),
    { invalidate: [["referrals"], ["customer"]], success: "Referral voided" },
  );
  return (
    <TableRow>
      <TableCell>
        <Person person={r.referrer} />
      </TableCell>
      <TableCell>
        <Person person={r.friend} />
      </TableCell>
      <TableCell className="font-mono text-sm">{r.code}</TableCell>
      <TableCell>
        {r.firstOrder ? (
          <div className="grid gap-1">
            <Link href={`/orders/${r.firstOrder.id}`} className="font-mono text-sm hover:underline">
              {r.firstOrder.orderNumber}
            </Link>
            <div className="flex items-center gap-2">
              <StatusBadge status={r.firstOrder.status} />
              <span className="tabular text-xs text-muted-foreground">{rupees(r.firstOrder.totalPaise)}</span>
            </div>
          </div>
        ) : (
          <span className="text-muted-foreground">None</span>
        )}
      </TableCell>
      <TableCell>
        <ReferralChip status={r.status} />
        {r.rewardedAt ? <div className="mt-1 text-xs text-muted-foreground">{dateTime(r.rewardedAt)}</div> : null}
      </TableCell>
      <TableCell className="font-mono text-sm">{r.rewardCode ?? <span className="font-sans text-muted-foreground">–</span>}</TableCell>
      <TableCell className="whitespace-nowrap text-sm">{dateTime(r.createdAt)}</TableCell>
      <TableCell className="text-right">
        {r.status !== "VOID" ? (
          <ConfirmDialog
            destructive
            title="Void this referral?"
            confirmLabel="Void referral"
            cancelLabel="Keep referral"
            description={
              r.rewardCode
                ? `${r.referrer.name ?? "The referrer"}'s reward code ${r.rewardCode} is switched off if it has not been used. The friend's discount on their first order stays. This cannot be undone.`
                : `${r.referrer.name ?? "The referrer"} will not get a reward when the friend's first order is delivered. The friend's discount stays. This cannot be undone.`
            }
            trigger={
              <Button size="sm" variant="ghost" className="text-destructive">
                <Ban /> Void
              </Button>
            }
            onConfirm={() => voidIt.mutateAsync(undefined)}
          />
        ) : null}
      </TableCell>
    </TableRow>
  );
}

export default function ReferralsPage() {
  return (
    <Suspense>
      <Referrals />
    </Suspense>
  );
}
