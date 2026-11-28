"use client";

import { keepPreviousData, useQuery } from "@tanstack/react-query";
import { Phone } from "lucide-react";
import Link from "next/link";
import { useState } from "react";
import { EmptyState, ErrorState, Pager, TableSkeleton } from "@/components/page";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from "@/components/ui/table";
import { Tabs, TabsList, TabsTrigger } from "@/components/ui/tabs";
import { api, unwrap } from "@/lib/api/client";
import { date, phone, telHref } from "@/lib/format";

type Days = 30 | 60 | 90;
const PAGE_SIZE = 20;

/** Customers to call back: last order at least 30, 60 or 90 days ago, as of today (not the chosen range). */
export function LapsedCard() {
  const [days, setDays] = useState<Days>(30);
  const [page, setPage] = useState(1);
  const query = { days, page, pageSize: PAGE_SIZE };
  const lapsed = useQuery({
    queryKey: ["insights", "lapsed", query],
    queryFn: () => unwrap(api.GET("/v1/admin/insights/lapsed", { params: { query } })),
    placeholderData: keepPreviousData,
  });

  return (
    <Card>
      <CardHeader>
        <CardTitle className="text-base">Lapsed customers</CardTitle>
        <CardDescription>Last order at least this long ago, as of today. Longest ago first. Test accounts are left out.</CardDescription>
      </CardHeader>
      <CardContent className="grid gap-4">
        <Tabs
          value={String(days)}
          onValueChange={(v) => {
            setDays(Number(v) as Days);
            setPage(1);
          }}
        >
          <TabsList>
            <TabsTrigger value="30">30+ days</TabsTrigger>
            <TabsTrigger value="60">60+ days</TabsTrigger>
            <TabsTrigger value="90">90+ days</TabsTrigger>
          </TabsList>
        </Tabs>
        {lapsed.isError ? (
          <ErrorState error={lapsed.error} onRetry={() => void lapsed.refetch()} />
        ) : !lapsed.data ? (
          <TableSkeleton rows={4} />
        ) : lapsed.data.items.length === 0 ? (
          <EmptyState title="Nobody here" description={`No customer's last order was ${days} or more days ago.`} />
        ) : (
          <Table>
            <TableHeader>
              <TableRow>
                <TableHead>Customer</TableHead>
                <TableHead>Phone</TableHead>
                <TableHead className="text-right">Orders</TableHead>
                <TableHead>Last order</TableHead>
              </TableRow>
            </TableHeader>
            <TableBody>
              {lapsed.data.items.map((c) => (
                <TableRow key={c.id}>
                  <TableCell>
                    <Link href={`/customers/${c.id}`} className="font-medium hover:underline">
                      {c.name ?? "Unnamed customer"}
                    </Link>
                    {c.lastOrderPincode ? <div className="tabular text-xs text-muted-foreground">{c.lastOrderPincode}</div> : null}
                  </TableCell>
                  <TableCell>
                    {c.phone ? (
                      <a href={telHref(c.phone)} className="tabular inline-flex items-center gap-1.5 whitespace-nowrap hover:underline">
                        <Phone className="size-3.5" /> {phone(c.phone)}
                      </a>
                    ) : (
                      <span className="text-muted-foreground">{phone(null)}</span>
                    )}
                  </TableCell>
                  <TableCell className="tabular text-right">{c.orderCount}</TableCell>
                  <TableCell className="whitespace-nowrap">
                    <div className="text-sm">{date(c.lastOrderAt)}</div>
                    <div className="font-mono text-xs text-muted-foreground">{c.lastOrderNumber}</div>
                  </TableCell>
                </TableRow>
              ))}
            </TableBody>
          </Table>
        )}
        {lapsed.data ? <Pager page={page} pageSize={lapsed.data.pageSize} total={lapsed.data.total} onPage={setPage} /> : null}
      </CardContent>
    </Card>
  );
}
