import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import type { PaymentMix, PaymentMixBucket } from "@/lib/api/types";
import { rupees } from "@/lib/format";

export const BUCKET_META: Record<PaymentMixBucket, { label: string; hint: string; bar: string }> = {
  ONLINE_BEFORE_ARRIVAL: { label: "Online before arrival", hint: "Paid in the app before the partner picked up", bar: "bg-sky-500" },
  UPI_AT_DOOR: { label: "UPI at the door", hint: "Paid in the app after pickup, usually at the door", bar: "bg-violet-500" },
  UPI_SHOP: { label: "UPI to the shop QR", hint: "Partner showed the shop QR, staff confirmed", bar: "bg-teal-500" },
  CASH: { label: "Cash", hint: "Cash to the partner or at the shop", bar: "bg-emerald-500" },
  WAIVED: { label: "Waived", hint: "Money staff let go, at the amount still due", bar: "bg-zinc-400" },
};

/** The five ways orders get paid in the range: counts and rupees, with bars to scale against the largest amount. */
export function MixReport({ mix }: { mix: PaymentMix }) {
  const top = Math.max(1, ...mix.buckets.map((b) => b.amountPaise));
  const totalPaise = mix.buckets.filter((b) => b.bucket !== "WAIVED").reduce((sum, b) => sum + b.amountPaise, 0);
  const totalCount = mix.buckets.filter((b) => b.bucket !== "WAIVED").reduce((sum, b) => sum + b.count, 0);
  return (
    <div className="grid gap-6">
      <div className="grid grid-cols-1 gap-3 sm:grid-cols-3">
        <div className="flex flex-col gap-1 rounded-lg border bg-card p-4">
          <span className="text-xs font-medium text-muted-foreground">Money received</span>
          <span className="tabular text-2xl font-semibold tracking-tight">{rupees(totalPaise)}</span>
          <span className="text-xs text-muted-foreground">{totalCount} {totalCount === 1 ? "payment" : "payments"}, waived left out</span>
        </div>
        <div className="flex flex-col gap-1 rounded-lg border bg-card p-4">
          <span className="text-xs font-medium text-muted-foreground">Average days to collect</span>
          <span className="tabular text-2xl font-semibold tracking-tight">{mix.avgDaysToCollect == null ? "–" : mix.avgDaysToCollect.toFixed(1)}</span>
          <span className="text-xs text-muted-foreground">
            {mix.avgDaysToCollect == null ? "No order was paid after delivery in this range" : "From delivery to the payment that completed the order"}
          </span>
        </div>
      </div>
      <Card>
        <CardHeader>
          <CardTitle className="text-base">How orders were paid</CardTitle>
          <CardDescription>Payments are counted on the day they were confirmed. Bars are to scale against the largest amount.</CardDescription>
        </CardHeader>
        <CardContent>
          <ul className="grid gap-4">
            {mix.buckets.map((b) => {
              const meta = BUCKET_META[b.bucket];
              return (
                <li key={b.bucket} className="grid gap-1" data-bucket={b.bucket}>
                  <div className="flex flex-wrap items-baseline justify-between gap-x-3 text-sm">
                    <span className="font-medium">{meta.label}</span>
                    <span className="tabular">
                      <span className="font-medium">{rupees(b.amountPaise)}</span>
                      <span className="ml-2 text-xs text-muted-foreground">{b.count} {b.count === 1 ? "order" : "orders"}</span>
                    </span>
                  </div>
                  <div className="h-2 overflow-hidden rounded-full bg-muted" role="img" aria-label={`${meta.label}: ${rupees(b.amountPaise)}`}>
                    <div className={`h-full rounded-full ${meta.bar}`} style={{ width: `${(b.amountPaise / top) * 100}%` }} />
                  </div>
                  <span className="text-xs text-muted-foreground">{meta.hint}</span>
                </li>
              );
            })}
          </ul>
        </CardContent>
      </Card>
    </div>
  );
}
