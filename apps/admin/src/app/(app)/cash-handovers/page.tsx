"use client";

import { keepPreviousData, useQuery } from "@tanstack/react-query";
import { usePathname, useRouter, useSearchParams } from "next/navigation";
import { Suspense, useState } from "react";
import { EmptyState, ErrorState, PageBody, PageHeader, Pager, TableSkeleton } from "@/components/page";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from "@/components/ui/select";
import { api, unwrap } from "@/lib/api/client";
import type { CashHandover } from "@/lib/api/types";
import { rupees } from "@/lib/format";
import { HandoverCard } from "./_components/handover-list";
import { ReceiveDialog } from "./_components/receive-dialog";

const PAGE_SIZE = 20;
const ANY = "any";
const IS_DATE = /^\d{4}-\d{2}-\d{2}$/;
const DECIDED = [
  { value: "DECIDED", label: "Received and disputed" },
  { value: "RECEIVED", label: "Received" },
  { value: "DISPUTED", label: "Disputed" },
] as const;
type DecidedFilter = (typeof DECIDED)[number]["value"];

/** Handovers waiting to be counted: all of them, oldest at the bottom (the API sends newest first). */
function Pending({ onReceive }: { onReceive: (h: CashHandover) => void }) {
  const pending = useQuery({
    queryKey: ["cash-handovers", "pending"],
    queryFn: () => unwrap(api.GET("/v1/admin/cash-handovers", { params: { query: { status: "PENDING", pageSize: 100 } } })),
    refetchInterval: 30_000,
  });
  if (pending.isError) return <ErrorState error={pending.error} onRetry={() => void pending.refetch()} />;
  if (!pending.data) return <TableSkeleton rows={3} />;
  if (pending.data.items.length === 0) {
    return (
      <EmptyState
        title="No cash waiting"
        description="When a partner taps Hand over in the partner app, it shows here for you to count and mark received."
      />
    );
  }
  return (
    <div className="grid gap-3">
      {pending.data.items.map((h) => (
        <HandoverCard key={h.id} handover={h} onReceive={onReceive} />
      ))}
    </div>
  );
}

function History() {
  const router = useRouter();
  const pathname = usePathname();
  const params = useSearchParams();
  const status = (DECIDED.find((d) => d.value === params.get("status"))?.value ?? "DECIDED") as DecidedFilter;
  const driverId = params.get("driver") ?? "";
  const from = IS_DATE.test(params.get("from") ?? "") ? (params.get("from") as string) : "";
  const to = IS_DATE.test(params.get("to") ?? "") ? (params.get("to") as string) : "";
  const page = Number(params.get("page") ?? "1") || 1;

  function update(next: Record<string, string | null>) {
    const sp = new URLSearchParams(params.toString());
    for (const [key, value] of Object.entries(next)) {
      if (value === null || value === "") sp.delete(key);
      else sp.set(key, value);
    }
    if (!("page" in next)) sp.delete("page");
    router.replace(`${pathname}?${sp.toString()}`, { scroll: false });
  }

  const drivers = useQuery({ queryKey: ["drivers"], queryFn: () => unwrap(api.GET("/v1/admin/drivers")) });
  const query = { status, page, pageSize: PAGE_SIZE, ...(driverId ? { driverId } : {}), ...(from ? { from } : {}), ...(to ? { to } : {}) };
  const history = useQuery({
    queryKey: ["cash-handovers", "history", query],
    queryFn: () => unwrap(api.GET("/v1/admin/cash-handovers", { params: { query } })),
    placeholderData: keepPreviousData,
  });
  const filtered = Boolean(driverId || from || to || status !== "DECIDED");

  return (
    <section className="grid gap-4">
      <h2 className="text-lg font-semibold">History</h2>
      <div className="flex flex-wrap items-end gap-3">
        <div className="grid gap-1">
          <Label htmlFor="handover-status" className="text-xs text-muted-foreground">Status</Label>
          <Select value={status} onValueChange={(v) => update({ status: v === "DECIDED" ? null : v })}>
            <SelectTrigger id="handover-status" className="w-52">
              <SelectValue />
            </SelectTrigger>
            <SelectContent>
              {DECIDED.map((d) => (
                <SelectItem key={d.value} value={d.value}>{d.label}</SelectItem>
              ))}
            </SelectContent>
          </Select>
        </div>
        <div className="grid gap-1">
          <Label htmlFor="handover-partner" className="text-xs text-muted-foreground">Partner</Label>
          <Select value={driverId || ANY} onValueChange={(v) => update({ driver: v === ANY ? null : v })}>
            <SelectTrigger id="handover-partner" className="w-52">
              <SelectValue />
            </SelectTrigger>
            <SelectContent>
              <SelectItem value={ANY}>All partners</SelectItem>
              {(drivers.data ?? []).map((d) => (
                <SelectItem key={d.id} value={d.id}>{d.name ?? d.phone}</SelectItem>
              ))}
            </SelectContent>
          </Select>
        </div>
        <div className="grid gap-1">
          <Label htmlFor="handover-from" className="text-xs text-muted-foreground">From</Label>
          <Input id="handover-from" type="date" className="w-40" value={from} max={to || undefined} onChange={(e) => update({ from: e.target.value })} />
        </div>
        <div className="grid gap-1">
          <Label htmlFor="handover-to" className="text-xs text-muted-foreground">To</Label>
          <Input id="handover-to" type="date" className="w-40" value={to} min={from || undefined} onChange={(e) => update({ to: e.target.value })} />
        </div>
        {filtered ? (
          <Button variant="ghost" onClick={() => router.replace(pathname)}>
            Clear filters
          </Button>
        ) : null}
      </div>
      {history.isError ? (
        <ErrorState error={history.error} onRetry={() => void history.refetch()} />
      ) : !history.data ? (
        <TableSkeleton rows={3} />
      ) : history.data.items.length === 0 ? (
        <EmptyState title={filtered ? "No handovers match" : "No handovers counted yet"} description="Received and disputed handovers show here." />
      ) : (
        <>
          <div className="grid gap-3">
            {history.data.items.map((h) => (
              <HandoverCard key={h.id} handover={h} />
            ))}
          </div>
          <Pager page={page} pageSize={PAGE_SIZE} total={history.data.total} onPage={(p) => update({ page: String(p) })} />
        </>
      )}
    </section>
  );
}

function CashHandovers() {
  const [receiving, setReceiving] = useState<CashHandover | null>(null);
  const totals = useQuery({
    queryKey: ["cash-handovers", "pending"],
    queryFn: () => unwrap(api.GET("/v1/admin/cash-handovers", { params: { query: { status: "PENDING", pageSize: 100 } } })),
  });
  const waiting = totals.data?.pendingPaise ?? 0;
  return (
    <>
      <PageHeader
        title="Cash handovers"
        description={
          waiting > 0
            ? `${rupees(waiting)} handed over by partners and waiting to be counted.`
            : "Cash partners collected at deliveries and handed in at the shop."
        }
      />
      <PageBody className="gap-8">
        <section className="grid gap-4">
          <h2 className="text-lg font-semibold">Waiting to be counted</h2>
          <Pending onReceive={setReceiving} />
        </section>
        <History />
      </PageBody>
      {receiving ? <ReceiveDialog handover={receiving} onClose={() => setReceiving(null)} /> : null}
    </>
  );
}

export default function CashHandoversPage() {
  return (
    <Suspense>
      <CashHandovers />
    </Suspense>
  );
}
