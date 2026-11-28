import Link from "next/link";
import { EmptyState } from "@/components/page";
import { averageStars, Stars } from "@/components/stars";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from "@/components/ui/table";
import type { Insights, OnTimeRate } from "@/lib/api/types";
import { dateTime, rupees } from "@/lib/format";
import { cn } from "@/lib/utils";

export function percent(rate: number | null | undefined): string {
  return rate == null ? "–" : `${Math.round(rate * 100)}%`;
}

function onTimeLabel(r: OnTimeRate): string {
  return r.total === 0 ? "No legs" : `${r.onTime} of ${r.total}`;
}

/** Below 80% on time is worth a look; below 60% is a problem. */
function rateTone(rate: number | null): string {
  if (rate == null) return "";
  if (rate < 0.6) return "text-destructive";
  if (rate < 0.8) return "text-amber-700 dark:text-amber-400";
  return "";
}

function Tile({ label, value, sub, className }: { label: string; value: React.ReactNode; sub?: React.ReactNode; className?: string }) {
  return (
    <div className="flex flex-col gap-1 rounded-lg border bg-card p-4">
      <span className="text-xs font-medium text-muted-foreground">{label}</span>
      <span className={cn("tabular text-2xl font-semibold tracking-tight", className)}>{value}</span>
      {sub ? <span className="tabular text-xs text-muted-foreground">{sub}</span> : null}
    </div>
  );
}

export function StatTiles({ data }: { data: Insights }) {
  const c = data.customers;
  const t = data.onTime;
  const r = data.ratings;
  return (
    <div className="grid grid-cols-2 gap-3 md:grid-cols-3 xl:grid-cols-6">
      <Tile label="New customers" value={c.newCustomers} sub="Signed up in the range" />
      <Tile label="Active customers" value={c.activeCustomers} sub={`${c.repeatCustomers} ordered 2 or more times`} />
      <Tile label="Repeat rate" value={percent(c.repeatRate)} sub={c.medianDaysBetweenOrders != null ? `Median ${Math.round(c.medianDaysBetweenOrders)} days between orders` : "Too few repeat orders yet"} />
      <Tile label="Pickups on time" value={percent(t.pickup.rate)} sub={onTimeLabel(t.pickup)} className={rateTone(t.pickup.rate)} />
      <Tile label="Deliveries on time" value={percent(t.delivery.rate)} sub={onTimeLabel(t.delivery)} className={rateTone(t.delivery.rate)} />
      <Tile
        label="Average rating"
        value={r.averageStars == null ? "–" : `${averageStars(r.averageStars)} ★`}
        sub={r.count === 0 ? "No ratings yet" : `${r.count} ${r.count === 1 ? "rating" : "ratings"}`}
      />
    </div>
  );
}

/** Sign-up cohort in the range, step by step. Bars are to scale against sign-ups. */
export function FunnelCard({ funnel }: { funnel: Insights["funnel"] }) {
  const steps = [
    { label: "Signed up", value: funnel.signedUp },
    { label: "Saved an address", value: funnel.savedAddress },
    { label: "Placed an order", value: funnel.placedOrder },
    { label: "Order delivered", value: funnel.delivered },
    { label: "Ordered again", value: funnel.secondOrder },
  ];
  const top = Math.max(1, funnel.signedUp);
  return (
    <Card>
      <CardHeader>
        <CardTitle className="text-base">Sign-up funnel</CardTitle>
        <CardDescription>Customers who signed up in the range, and how far they have got since.</CardDescription>
      </CardHeader>
      <CardContent>
        {funnel.signedUp === 0 ? (
          <p className="text-sm text-muted-foreground">Nobody signed up in this range.</p>
        ) : (
          <ol className="grid gap-3">
            {steps.map((s, i) => {
              const prev = i === 0 ? null : steps[i - 1].value;
              return (
                <li key={s.label} className="grid gap-1">
                  <div className="flex items-baseline justify-between gap-3 text-sm">
                    <span>{s.label}</span>
                    <span className="tabular">
                      <span className="font-medium">{s.value}</span>
                      {prev != null ? <span className="ml-2 text-xs text-muted-foreground">{prev > 0 ? percent(s.value / prev) : "–"} of previous</span> : null}
                    </span>
                  </div>
                  <div className="h-2 overflow-hidden rounded-full bg-muted">
                    <div className="h-full rounded-full bg-primary" style={{ width: `${(s.value / top) * 100}%` }} />
                  </div>
                </li>
              );
            })}
          </ol>
        )}
      </CardContent>
    </Card>
  );
}

export function LapsedSummary({ lapsed }: { lapsed: Insights["customers"]["lapsed"] }) {
  return (
    <div className="grid grid-cols-3 gap-3">
      <Tile label="30–59 days" value={lapsed.days30} sub="since last order" />
      <Tile label="60–89 days" value={lapsed.days60} sub="since last order" />
      <Tile label="90+ days" value={lapsed.days90} sub="since last order" />
    </div>
  );
}

export function OnTimeCard({ onTime }: { onTime: Insights["onTime"] }) {
  return (
    <Card>
      <CardHeader>
        <CardTitle className="text-base">On time by partner</CardTitle>
        <CardDescription>On time = picked up or delivered before the booked window ended.</CardDescription>
      </CardHeader>
      <CardContent>
        {onTime.partners.length === 0 ? (
          <p className="text-sm text-muted-foreground">No pickups or deliveries in this range.</p>
        ) : (
          <Table>
            <TableHeader>
              <TableRow>
                <TableHead>Partner</TableHead>
                <TableHead className="text-right">Pickups</TableHead>
                <TableHead className="text-right">Deliveries</TableHead>
              </TableRow>
            </TableHeader>
            <TableBody>
              {onTime.partners.map((p) => (
                <TableRow key={p.driverId}>
                  <TableCell className="font-medium">{p.name ?? "Unnamed partner"}</TableCell>
                  <RateCell rate={p.pickup} />
                  <RateCell rate={p.delivery} />
                </TableRow>
              ))}
            </TableBody>
          </Table>
        )}
      </CardContent>
    </Card>
  );
}

function RateCell({ rate }: { rate: OnTimeRate }) {
  return (
    <TableCell className="tabular text-right">
      <span className={cn("font-medium", rateTone(rate.rate))}>{percent(rate.rate)}</span>
      <div className="text-xs text-muted-foreground">{onTimeLabel(rate)}</div>
    </TableCell>
  );
}

export function LocalitiesCard({ localities }: { localities: Insights["localities"] }) {
  return (
    <Card>
      <CardHeader>
        <CardTitle className="text-base">Localities</CardTitle>
        <CardDescription>By pickup PIN code, busiest first. Cancelled orders are left out.</CardDescription>
      </CardHeader>
      <CardContent>
        {localities.length === 0 ? (
          <p className="text-sm text-muted-foreground">No orders in this range.</p>
        ) : (
          <Table>
            <TableHeader>
              <TableRow>
                <TableHead>Area</TableHead>
                <TableHead className="text-right">Orders</TableHead>
                <TableHead className="text-right">Revenue</TableHead>
                <TableHead className="text-right">Average basket</TableHead>
              </TableRow>
            </TableHeader>
            <TableBody>
              {localities.map((l) => (
                <TableRow key={`${l.pincode}-${l.area ?? ""}`}>
                  <TableCell>
                    <div className="font-medium">{l.area ?? "Area not named"}</div>
                    <div className="tabular text-xs text-muted-foreground">{l.pincode}</div>
                  </TableCell>
                  <TableCell className="tabular text-right">{l.orders}</TableCell>
                  <TableCell className="tabular text-right">{rupees(l.revenuePaise)}</TableCell>
                  <TableCell className="tabular text-right">{rupees(l.averageBasketPaise)}</TableCell>
                </TableRow>
              ))}
            </TableBody>
          </Table>
        )}
      </CardContent>
    </Card>
  );
}

export function RatingsCard({ ratings }: { ratings: Insights["ratings"] }) {
  const max = Math.max(1, ...ratings.distribution);
  return (
    <Card>
      <CardHeader>
        <CardTitle className="text-base">Ratings</CardTitle>
        <CardDescription>Stars customers gave delivered orders in the range.</CardDescription>
      </CardHeader>
      <CardContent className="grid gap-6">
        {ratings.count === 0 ? (
          <p className="text-sm text-muted-foreground">No ratings in this range.</p>
        ) : (
          <>
            <div className="flex items-center gap-3">
              <span className="tabular text-3xl font-semibold">{averageStars(ratings.averageStars)}</span>
              <div className="grid gap-0.5">
                <Stars value={ratings.averageStars ?? 0} />
                <span className="text-xs text-muted-foreground">
                  {ratings.count} {ratings.count === 1 ? "rating" : "ratings"}
                </span>
              </div>
            </div>
            <ul className="grid gap-1.5" aria-label="Ratings per star">
              {[5, 4, 3, 2, 1].map((star) => {
                const n = ratings.distribution[star - 1] ?? 0;
                return (
                  <li key={star} className="grid grid-cols-[2.5rem_1fr_2.5rem] items-center gap-2 text-sm">
                    <span className="tabular text-muted-foreground">{star} ★</span>
                    <div className="h-2 overflow-hidden rounded-full bg-muted">
                      <div className={cn("h-full rounded-full", star <= 3 ? "bg-amber-500" : "bg-primary")} style={{ width: `${(n / max) * 100}%` }} />
                    </div>
                    <span className="tabular text-right">{n}</span>
                  </li>
                );
              })}
            </ul>
            {ratings.partners.length > 0 ? (
              <Table>
                <TableHeader>
                  <TableRow>
                    <TableHead>Partner</TableHead>
                    <TableHead className="text-right">Ratings</TableHead>
                    <TableHead className="text-right">Average</TableHead>
                  </TableRow>
                </TableHeader>
                <TableBody>
                  {ratings.partners.map((p) => (
                    <TableRow key={p.driverId}>
                      <TableCell className="font-medium">{p.name ?? "Unnamed partner"}</TableCell>
                      <TableCell className="tabular text-right">{p.count}</TableCell>
                      <TableCell className={cn("tabular text-right font-medium", p.averageStars < 3.5 && "text-amber-700 dark:text-amber-400")}>
                        {averageStars(p.averageStars)} ★
                      </TableCell>
                    </TableRow>
                  ))}
                </TableBody>
              </Table>
            ) : null}
          </>
        )}
      </CardContent>
    </Card>
  );
}

export function LowRatingsCard({ low }: { low: Insights["ratings"]["low"] }) {
  return (
    <Card>
      <CardHeader>
        <CardTitle className="text-base">Low ratings</CardTitle>
        <CardDescription>The last 20 ratings of 3★ or fewer. Open the order to follow up.</CardDescription>
      </CardHeader>
      <CardContent>
        {low.length === 0 ? (
          <EmptyState title="No low ratings" description="Ratings of 3 stars or fewer appear here." />
        ) : (
          <ul className="divide-y">
            {low.map((r) => (
              <li key={r.orderId}>
                <Link href={`/orders/${r.orderId}`} className="-mx-2 grid gap-1 rounded-md px-2 py-3 hover:bg-accent/50">
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <span className="flex items-center gap-2">
                      <Stars value={r.stars} />
                      <span className="font-mono text-sm">{r.orderNumber}</span>
                    </span>
                    <span className="text-xs text-muted-foreground">{dateTime(r.createdAt)}</span>
                  </div>
                  <div className="text-sm">
                    <span className="font-medium">{r.customerName ?? "Unnamed customer"}</span>
                    {r.comment ? <span className="text-muted-foreground">: {r.comment}</span> : <span className="text-muted-foreground"> left no comment</span>}
                  </div>
                </Link>
              </li>
            ))}
          </ul>
        )}
      </CardContent>
    </Card>
  );
}
