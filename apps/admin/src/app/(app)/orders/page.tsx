"use client";

import { keepPreviousData, useQuery } from "@tanstack/react-query";
import { AlertTriangle, Plus, Search, Undo2, X, Zap } from "lucide-react";
import Link from "next/link";
import { usePathname, useRouter, useSearchParams } from "next/navigation";
import { Suspense, useEffect, useState } from "react";
import { EmptyState, ErrorState, PageBody, PageHeader, Pager, TableSkeleton } from "@/components/page";
import { ExpressBadge, PaymentBadge, StatusBadge } from "@/components/status";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from "@/components/ui/select";
import { Label } from "@/components/ui/label";
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from "@/components/ui/table";
import { Tabs, TabsList, TabsTrigger } from "@/components/ui/tabs";
import { api, unwrap } from "@/lib/api/client";
import type { OrderStatus } from "@/lib/api/types";
import { calendarDate, phone, relativeTime, rupees } from "@/lib/format";
import { ORDER_STATUSES, ORDER_TABS, STATUS } from "@/lib/order-status";
import { cn } from "@/lib/utils";
import { useDebounced } from "@/hooks/use-debounced";
import { OrderCards } from "./_components/order-cards";

const PAGE_SIZE = 25;


function OrdersBoard() {
  const router = useRouter();
  const pathname = usePathname();
  const params = useSearchParams();

  const singleStatus = params.get("status") as OrderStatus | null;
  const refundDue = params.get("refundDue") === "1";
  const tab = singleStatus || refundDue ? null : (params.get("tab") ?? "active");
  const attention = params.get("attention") === "1";
  const page = Number(params.get("page") ?? "1") || 1;
  const pickupFrom = params.get("from") ?? "";
  const pickupTo = params.get("to") ?? "";
  const createdFrom = params.get('createdFrom') ?? ''; const createdTo = params.get('createdTo') ?? '';
  const deliveryFrom = params.get('deliveryFrom') ?? ''; const deliveryTo = params.get('deliveryTo') ?? '';
  const dateType = params.get('dateType') ?? (createdFrom || createdTo ? 'created' : deliveryFrom || deliveryTo ? 'delivery' : 'pickup');
  const dateFrom = dateType === 'created' ? createdFrom : dateType === 'delivery' ? deliveryFrom : pickupFrom;
  const dateTo = dateType === 'created' ? createdTo : dateType === 'delivery' ? deliveryTo : pickupTo;
  const excludeCancelled = params.get('excludeCancelled') === '1';
  const approvalPending = params.get('approvalPending') === '1'; const unpaid = params.get('unpaid') === '1';
  const express = params.get("express") === "1";
  // Orders where this partner holds the pickup or the delivery.
  const driverId = params.get("driver") ?? "";
  const overdue = ['pickup', 'delivery'].includes(params.get('overdue') ?? '') ? params.get('overdue') as 'pickup' | 'delivery' : undefined;
  const [search, setSearch] = useState(params.get("q") ?? "");
  const q = useDebounced(search.trim(), 300);

  function update(next: Record<string, string | null>) {
    const sp = new URLSearchParams(params.toString());
    for (const [k, v] of Object.entries(next)) {
      if (v === null || v === "") sp.delete(k);
      else sp.set(k, v);
    }
    if (!("page" in next)) sp.delete("page");
    router.replace(`${pathname}?${sp.toString()}`, { scroll: false });
  }

  useEffect(() => {
    if ((params.get("q") ?? "") !== q) update({ q: q || null });
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [q]);

  const statuses: OrderStatus[] = singleStatus && ORDER_STATUSES.includes(singleStatus)
    ? [singleStatus]
    : (ORDER_TABS.find((t) => t.key === tab)?.statuses ?? []);

  const query = {
    page,
    pageSize: PAGE_SIZE,
    ...(statuses.length ? { status: statuses } : {}),
    ...(q ? { search: q } : {}),
    ...(attention ? { dispatchFailed: true } : {}),
    ...(refundDue ? { refundDue: true } : {}),
    ...(pickupFrom ? { pickupFrom } : {}),
    ...(pickupTo ? { pickupTo } : {}),
    ...(createdFrom ? { createdFrom } : {}), ...(createdTo ? { createdTo } : {}),
    ...(deliveryFrom ? { deliveryFrom } : {}), ...(deliveryTo ? { deliveryTo } : {}),
    ...(excludeCancelled ? { excludeCancelled: true } : {}), ...(approvalPending ? { approvalPending: true } : {}),
    ...(unpaid ? { unpaid: true } : {}), ...(overdue ? { overdue } : {}),
    ...(express ? { express: true } : {}),
    ...(driverId ? { driverId } : {}),
  };
  const orders = useQuery({
    queryKey: ["orders", query],
    queryFn: () => unwrap(api.GET("/v1/admin/orders", { params: { query } })),
    placeholderData: keepPreviousData,
    refetchInterval: 30_000,
  });
  const drivers = useQuery({ queryKey: ["drivers"], queryFn: () => unwrap(api.GET("/v1/admin/drivers")) });

  const filtered = Boolean(driverId || q || attention || refundDue || pickupFrom || pickupTo || singleStatus || createdFrom || createdTo || deliveryFrom || deliveryTo || excludeCancelled || approvalPending || unpaid || overdue || express);

  return (
    <>
      <PageHeader
        title="Orders"
        description="Every order, from booking to doorstep."
        actions={
          <Button asChild>
            <Link href="/orders/new">
              <Plus /> New order
            </Link>
          </Button>
        }
      />
      <PageBody className="gap-4">
        <div className="flex flex-col gap-3">
          <Tabs value={tab ?? ""} onValueChange={(v) => update({ tab: v, status: null, refundDue: null })}>
            <div className="-mx-4 overflow-x-auto px-4 md:mx-0 md:px-0">
              <TabsList className="w-max">
                {ORDER_TABS.map((t) => (
                  <TabsTrigger key={t.key} value={t.key}>
                    {t.label}
                  </TabsTrigger>
                ))}
              </TabsList>
            </div>
          </Tabs>
          <div className="flex flex-wrap items-end gap-3">
            <div className="relative min-w-56 flex-1 sm:max-w-xs">
              <Search className="pointer-events-none absolute left-2.5 top-1/2 size-4 -translate-y-1/2 text-muted-foreground" />
              <Input
                aria-label="Search orders"
                placeholder="Order number, phone or name"
                className="pl-8"
                value={search}
                onChange={(e) => setSearch(e.target.value)}
              />
            </div>
            <div className="grid gap-1"><Label htmlFor="order-date-type">Date type</Label><Select value={dateType} onValueChange={(v) => update({ dateType: v, from: null, to: null, createdFrom: null, createdTo: null, deliveryFrom: null, deliveryTo: null })}><SelectTrigger id="order-date-type" className="w-40"><SelectValue /></SelectTrigger><SelectContent><SelectItem value="pickup">Pickup date</SelectItem><SelectItem value="delivery">Delivery date</SelectItem><SelectItem value="created">Order placed</SelectItem></SelectContent></Select></div>
            <div className="grid gap-1">
              <Label htmlFor="from" className="text-xs text-muted-foreground">From</Label>
              <Input id="from" type="date" className="w-40" value={dateFrom} onChange={(e) => update({ [dateType === 'created' ? 'createdFrom' : dateType === 'delivery' ? 'deliveryFrom' : 'from']: e.target.value })} />
            </div>
            <div className="grid gap-1">
              <Label htmlFor="to" className="text-xs text-muted-foreground">To</Label>
              <Input id="to" type="date" className="w-40" value={dateTo} onChange={(e) => update({ [dateType === 'created' ? 'createdTo' : dateType === 'delivery' ? 'deliveryTo' : 'to']: e.target.value })} />
            </div>
            <Button
              variant={attention ? "default" : "outline"}
              onClick={() => update({ attention: attention ? null : "1" })}
              aria-pressed={attention}
            >
              <AlertTriangle /> Needs a partner
            </Button>
            <Button
              variant={refundDue ? "default" : "outline"}
              onClick={() => update({ refundDue: refundDue ? null : "1", tab: null, status: null })}
              aria-pressed={refundDue}
            >
              <Undo2 /> Refund due
            </Button>
            <Button variant={approvalPending ? 'default' : 'outline'} aria-pressed={approvalPending} onClick={() => update({ approvalPending: approvalPending ? null : '1', tab: 'all', status: null })}>Price approval pending</Button>
            <Button variant={express ? "default" : "outline"} aria-pressed={express} onClick={() => update({ express: express ? null : "1" })}>
              <Zap /> Express
            </Button>
            <Button variant={unpaid ? 'default' : 'outline'} aria-pressed={unpaid} onClick={() => update({ unpaid: unpaid ? null : '1', excludeCancelled: '1' })}>Balance due</Button>
            <div className="grid gap-1">
              <Label htmlFor="order-partner">Partner</Label>
              <Select value={driverId || "any"} onValueChange={(v) => update({ driver: v === "any" ? null : v })}>
                <SelectTrigger id="order-partner" className="w-44">
                  <SelectValue placeholder="Any partner" />
                </SelectTrigger>
                <SelectContent>
                  <SelectItem value="any">Any partner</SelectItem>
                  {(drivers.data ?? []).map((d) => (
                    <SelectItem key={d.id} value={d.id}>
                      {d.name ?? phone(d.phone)}
                      {d.isActive ? "" : " (inactive)"}
                    </SelectItem>
                  ))}
                  {driverId && drivers.data && !drivers.data.some((d) => d.id === driverId) ? (
                    <SelectItem value={driverId}>Unknown partner</SelectItem>
                  ) : null}
                </SelectContent>
              </Select>
            </div>
            <div className="grid gap-1"><Label htmlFor="order-overdue">Late orders</Label><Select value={overdue ?? 'none'} onValueChange={(v) => update({ overdue: v === 'none' ? null : v, tab: 'all', status: null })}><SelectTrigger id="order-overdue" className="w-40"><SelectValue /></SelectTrigger><SelectContent><SelectItem value="none">All timings</SelectItem><SelectItem value="pickup">Pickup overdue</SelectItem><SelectItem value="delivery">Return overdue</SelectItem></SelectContent></Select></div>
            {excludeCancelled ? <Button variant="secondary" onClick={() => update({ excludeCancelled: null })}>Cancelled excluded <X /></Button> : null}
            {singleStatus ? (
              <Button variant="secondary" onClick={() => update({ status: null })}>
                {STATUS[singleStatus]?.label ?? singleStatus} <X />
              </Button>
            ) : null}
            {filtered ? (
              <Button
                variant="ghost"
                onClick={() => {
                  setSearch("");
                  router.replace(`${pathname}?tab=${tab ?? "active"}`);
                }}
              >
                Clear filters
              </Button>
            ) : null}
          </div>
        </div>

        {orders.isError ? (
          <ErrorState error={orders.error} onRetry={() => void orders.refetch()} />
        ) : !orders.data ? (
          <TableSkeleton />
        ) : orders.data.items.length === 0 ? (
          <EmptyState
            title={filtered ? "No orders match these filters" : "No orders here yet"}
            description={filtered ? "Try a different search or clear the filters." : "Orders placed in the app or by phone appear here."}
          />
        ) : (
          <div className={cn("transition-opacity", orders.isPlaceholderData && "opacity-60")}>
            {/* Phones get stacked cards; the wide table needs a tablet or larger. */}
            <OrderCards orders={orders.data.items} className="md:hidden" />
            <div className="hidden rounded-lg border bg-card md:block">
              <Table>
                <TableHeader>
                  <TableRow>
                    <TableHead>Order</TableHead>
                    <TableHead>Customer</TableHead>
                    <TableHead>Pickup</TableHead>
                    <TableHead>Delivery</TableHead>
                    <TableHead className="text-right">Amount</TableHead>
                    <TableHead>Status</TableHead>
                    <TableHead>Partner</TableHead>
                  </TableRow>
                </TableHeader>
                <TableBody>
                  {orders.data.items.map((o) => {
                    const partner = o.deliveryDriver ?? o.pickupDriver;
                    return (
                      <TableRow
                        key={o.id}
                        className="cursor-pointer"
                        onClick={() => router.push(`/orders/${o.id}`)}
                      >
                        <TableCell>
                          <Link href={`/orders/${o.id}`} className="font-mono font-medium hover:underline" onClick={(e) => e.stopPropagation()}>
                            {o.orderNumber}
                          </Link>
                          <div className="text-xs text-muted-foreground">{relativeTime(o.createdAt)}{o.source === "ADMIN" ? " · by phone" : ""}</div>
                          {o.isExpress ? <ExpressBadge className="mt-1" /> : null}
                        </TableCell>
                        <TableCell>
                          <div className="font-medium">{o.customer?.name ?? "—"}</div>
                          <div className="text-xs text-muted-foreground">{o.customer ? phone(o.customer.phone) : ""}</div>
                        </TableCell>
                        <TableCell className="whitespace-nowrap">
                          <div>{calendarDate(o.pickupDate)}</div>
                          <div className="text-xs text-muted-foreground">{o.pickupSlotLabel}</div>
                        </TableCell>
                        <TableCell className="whitespace-nowrap">
                          <div>{calendarDate(o.deliveryDate)}</div>
                          <div className="text-xs text-muted-foreground">{o.deliverySlotLabel}</div>
                        </TableCell>
                        <TableCell className="text-right">
                          <div className="tabular font-medium">{rupees(o.totalPaise)}</div>
                          <div className="flex justify-end gap-1 text-xs text-muted-foreground">
                            {o.paymentMethod === "COD" ? "Cash" : "Online"} · <PaymentBadge status={o.paymentStatus} />
                          </div>
                        </TableCell>
                        <TableCell>
                          <div className="flex flex-col items-start gap-1">
                            <StatusBadge status={o.status} />
                            {o.dispatchFailedAt ? (
                              <span className="inline-flex items-center gap-1 text-xs text-amber-700 dark:text-amber-300">
                                <AlertTriangle className="size-3" /> No partner found
                              </span>
                            ) : null}
                          </div>
                        </TableCell>
                        <TableCell className="text-sm">{partner?.name ?? <span className="text-muted-foreground">—</span>}</TableCell>
                      </TableRow>
                    );
                  })}
                </TableBody>
              </Table>
            </div>
          </div>
        )}
        {orders.data ? (
          <Pager page={orders.data.page} pageSize={orders.data.pageSize} total={orders.data.total} onPage={(p) => update({ page: String(p) })} />
        ) : null}
      </PageBody>
    </>
  );
}

export default function OrdersPage() {
  return (
    <Suspense>
      <OrdersBoard />
    </Suspense>
  );
}
