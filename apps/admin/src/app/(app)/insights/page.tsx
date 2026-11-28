"use client";

import { keepPreviousData, useQuery } from "@tanstack/react-query";
import { RotateCw } from "lucide-react";
import { usePathname, useRouter, useSearchParams } from "next/navigation";
import { Suspense } from "react";
import { ErrorState, PageBody, PageHeader } from "@/components/page";
import { Button } from "@/components/ui/button";
import { Skeleton } from "@/components/ui/skeleton";
import { api, unwrap } from "@/lib/api/client";
import { calendarDate, dateTime } from "@/lib/format";
import { LapsedCard } from "./_components/lapsed";
import { DateRange, presetRange, rangeError } from "./_components/range";
import { FunnelCard, LapsedSummary, LocalitiesCard, LowRatingsCard, OnTimeCard, RatingsCard, StatTiles } from "./_components/sections";

function InsightsView() {
  const params = useSearchParams();
  const router = useRouter();
  const path = usePathname();

  // Default: the last 30 days. A bad range in the link falls back to it.
  const fallback = presetRange(30);
  const asked = { from: params.get("from") ?? fallback.from, to: params.get("to") ?? fallback.to };
  const range = rangeError(asked.from, asked.to) ? fallback : asked;

  const insights = useQuery({
    queryKey: ["insights", range],
    queryFn: () => unwrap(api.GET("/v1/admin/insights", { params: { query: range } })),
    placeholderData: keepPreviousData,
    // The SQL is heavy for the free server; the numbers barely move within a few minutes.
    staleTime: 5 * 60_000,
  });

  const d = insights.data;
  return (
    <>
      <PageHeader
        title="Insights"
        description="Repeat customers, on-time pickups and deliveries, localities and ratings. Dates are IST; test accounts and cancelled orders are left out."
        actions={
          <Button variant="outline" size="sm" disabled={insights.isFetching} onClick={() => void insights.refetch()}>
            <RotateCw /> Refresh
          </Button>
        }
      />
      <PageBody>
        <DateRange
          from={range.from}
          to={range.to}
          onChange={(r) => router.replace(`${path}?from=${r.from}&to=${r.to}`, { scroll: false })}
        />
        <p role="status" className="-mt-3 text-xs text-muted-foreground">
          {insights.isFetching
            ? "Working out the numbers…"
            : d
              ? `${calendarDate(d.from)} to ${calendarDate(d.to)} · worked out ${dateTime(d.generatedAt)}`
              : ""}
        </p>
        {insights.isError && !d ? (
          <ErrorState error={insights.error} onRetry={() => void insights.refetch()} />
        ) : !d ? (
          <div className="grid gap-4">
            <div className="grid grid-cols-2 gap-3 md:grid-cols-3 xl:grid-cols-6">
              {Array.from({ length: 6 }, (_, i) => (
                <Skeleton key={i} className="h-24" />
              ))}
            </div>
            <Skeleton className="h-72" />
          </div>
        ) : (
          <div className={insights.isPlaceholderData ? "grid gap-6 opacity-60 transition-opacity" : "grid gap-6"}>
            <StatTiles data={d} />
            <div className="grid gap-6 xl:grid-cols-2">
              <FunnelCard funnel={d.funnel} />
              <OnTimeCard onTime={d.onTime} />
            </div>
            <div className="grid gap-6 xl:grid-cols-2">
              <RatingsCard ratings={d.ratings} />
              <LowRatingsCard low={d.ratings.low} />
            </div>
            <LocalitiesCard localities={d.localities} />
            <section className="grid gap-3" aria-labelledby="lapsed-heading">
              <h2 id="lapsed-heading" className="text-sm font-medium">
                Customers who have not ordered lately
              </h2>
              <LapsedSummary lapsed={d.customers.lapsed} />
            </section>
          </div>
        )}
        <LapsedCard />
      </PageBody>
    </>
  );
}

export default function InsightsPage() {
  return (
    <Suspense>
      <InsightsView />
    </Suspense>
  );
}
