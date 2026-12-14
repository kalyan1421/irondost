"use client";

import { keepPreviousData, useQuery } from "@tanstack/react-query";
import { Search } from "lucide-react";
import Link from "next/link";
import { usePathname, useRouter, useSearchParams } from "next/navigation";
import { Suspense, useEffect, useState } from "react";
import { RejectUpiDialog, WaiveDialog } from "@/components/dues-dialogs";
import { EmptyState, ErrorState, PageBody, PageHeader, Pager, TableSkeleton } from "@/components/page";
import { RecordCashDialog } from "@/components/record-cash-dialog";
import { Button } from "@/components/ui/button";
import { Checkbox } from "@/components/ui/checkbox";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { useDebounced } from "@/hooks/use-debounced";
import { api, unwrap } from "@/lib/api/client";
import { rupees } from "@/lib/format";
import { DuesTable, type DueAction } from "./_components/dues-table";

const PAGE_SIZE = 20;

function Tile({ label, value, sub }: { label: string; value: React.ReactNode; sub?: string }) {
  return (
    <div className="flex flex-col gap-1 rounded-lg border bg-card p-4">
      <span className="text-xs font-medium text-muted-foreground">{label}</span>
      <span className="tabular text-2xl font-semibold tracking-tight">{value}</span>
      {sub ? <span className="text-xs text-muted-foreground">{sub}</span> : null}
    </div>
  );
}

function Dues() {
  const router = useRouter();
  const pathname = usePathname();
  const params = useSearchParams();
  const page = Number(params.get("page") ?? "1") || 1;
  const minDays = /^\d{1,3}$/.test(params.get("min") ?? "") ? Number(params.get("min")) : 0;
  const includeWaived = params.get("waived") === "1";
  const [search, setSearch] = useState(params.get("q") ?? "");
  const q = useDebounced(search.trim(), 300);
  const [action, setAction] = useState<DueAction | null>(null);

  function update(next: Record<string, string | null>) {
    const sp = new URLSearchParams(params.toString());
    for (const [key, value] of Object.entries(next)) {
      if (value === null || value === "") sp.delete(key);
      else sp.set(key, value);
    }
    if (!("page" in next)) sp.delete("page");
    router.replace(`${pathname}?${sp.toString()}`, { scroll: false });
  }
  useEffect(() => {
    if ((params.get("q") ?? "") !== q) update({ q: q || null });
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [q]);

  const summary = useQuery({
    queryKey: ["dues", "summary"],
    queryFn: () => unwrap(api.GET("/v1/admin/dues/summary")),
    refetchInterval: 60_000,
  });
  const query = { page, pageSize: PAGE_SIZE, ...(q ? { customer: q } : {}), ...(minDays > 0 ? { minDaysOverdue: minDays } : {}), ...(includeWaived ? { includeWaived: true } : {}) };
  const list = useQuery({
    queryKey: ["dues", "list", query],
    queryFn: () => unwrap(api.GET("/v1/admin/dues", { params: { query } })),
    placeholderData: keepPreviousData,
    refetchInterval: 60_000,
  });
  const filtered = Boolean(q || minDays > 0 || includeWaived);
  const s = summary.data;

  return (
    <>
      <PageHeader
        title="Dues"
        description="Delivered orders the customer has not fully paid. They cannot book again until it is paid or waived."
        actions={
          <Button variant="outline" asChild>
            <Link href="/payments/mix">Payment mix</Link>
          </Button>
        }
      />
      <PageBody className="gap-5">
        <div className="grid grid-cols-1 gap-3 sm:grid-cols-3">
          <Tile label="Total due" value={s ? rupees(s.totalDuePaise) : "–"} sub="Waived orders left out" />
          <Tile label="Orders in dues" value={s ? s.count : "–"} />
          <Tile label="Oldest" value={s ? `${s.oldestDays} ${s.oldestDays === 1 ? "day" : "days"}` : "–"} sub="Since delivery" />
        </div>

        <div className="flex flex-wrap items-end gap-3">
          <div className="relative min-w-56 flex-1 sm:max-w-xs">
            <Search className="pointer-events-none absolute left-2.5 top-1/2 size-4 -translate-y-1/2 text-muted-foreground" />
            <Input aria-label="Search customer" placeholder="Customer name or phone" className="pl-8" maxLength={60} value={search} onChange={(e) => setSearch(e.target.value)} />
          </div>
          <div className="grid gap-1">
            <Label htmlFor="dues-min-days" className="text-xs text-muted-foreground">Overdue at least (days)</Label>
            <Input
              id="dues-min-days"
              type="number"
              inputMode="numeric"
              min={0}
              max={999}
              className="w-32"
              value={minDays > 0 ? minDays : ""}
              placeholder="Any"
              onChange={(e) => update({ min: e.target.value && Number(e.target.value) > 0 ? String(Math.min(999, Math.floor(Number(e.target.value)))) : null })}
            />
          </div>
          <div className="flex h-9 items-center gap-2">
            <Checkbox id="dues-waived" checked={includeWaived} onCheckedChange={(v) => update({ waived: v === true ? "1" : null })} />
            <Label htmlFor="dues-waived" className="font-normal">Include waived</Label>
          </div>
          {filtered ? (
            <Button variant="ghost" onClick={() => { setSearch(""); router.replace(pathname); }}>
              Clear filters
            </Button>
          ) : null}
        </div>

        {list.isError && !list.data ? (
          <ErrorState error={list.error} onRetry={() => void list.refetch()} />
        ) : !list.data ? (
          <TableSkeleton />
        ) : list.data.items.length === 0 ? (
          <EmptyState
            title={filtered ? "No dues match" : "Nothing is due"}
            description={filtered ? "Try a different search or clear the filters." : "Every delivered order is paid. Orders delivered with money still owed show here."}
          />
        ) : (
          <>
            <p className="tabular text-sm text-muted-foreground">
              {list.data.total} {list.data.total === 1 ? "order" : "orders"} · {rupees(list.data.totalDuePaise)} due{filtered ? " in this view" : ""}
            </p>
            <DuesTable dues={list.data.items} onAction={setAction} />
            <Pager page={page} pageSize={PAGE_SIZE} total={list.data.total} onPage={(p) => update({ page: String(p) })} />
          </>
        )}
      </PageBody>
      {action?.kind === "cash" ? (
        <RecordCashDialog orderId={action.due.orderId} orderNumber={action.due.orderNumber} duePaise={action.due.duePaise} onClose={() => setAction(null)} />
      ) : null}
      {action?.kind === "waive" ? (
        <WaiveDialog orderId={action.due.orderId} orderNumber={action.due.orderNumber} duePaise={action.due.duePaise} onClose={() => setAction(null)} />
      ) : null}
      {action?.kind === "reject" && action.due.pendingUpiPaymentId ? (
        <RejectUpiDialog orderId={action.due.orderId} orderNumber={action.due.orderNumber} paymentId={action.due.pendingUpiPaymentId} onClose={() => setAction(null)} />
      ) : null}
    </>
  );
}

export default function DuesPage() {
  return (
    <Suspense>
      <Dues />
    </Suspense>
  );
}
