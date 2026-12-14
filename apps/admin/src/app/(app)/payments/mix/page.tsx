"use client";

import { keepPreviousData, useQuery } from "@tanstack/react-query";
import { ArrowLeft } from "lucide-react";
import Link from "next/link";
import { usePathname, useRouter, useSearchParams } from "next/navigation";
import { Suspense } from "react";
import { ErrorState, PageBody, PageHeader } from "@/components/page";
import { Skeleton } from "@/components/ui/skeleton";
import { api, unwrap } from "@/lib/api/client";
import { calendarDate } from "@/lib/format";
import { DateRange, presetRange, rangeError } from "../../insights/_components/range";
import { MixReport } from "./_components/mix-report";

function PaymentMixView() {
  const params = useSearchParams();
  const router = useRouter();
  const path = usePathname();

  // Default: the last 30 days. A bad range in the link falls back to it.
  const fallback = presetRange(30);
  const asked = { from: params.get("from") ?? fallback.from, to: params.get("to") ?? fallback.to };
  const range = rangeError(asked.from, asked.to) ? fallback : asked;

  const mix = useQuery({
    queryKey: ["dues", "mix", range],
    queryFn: () => unwrap(api.GET("/v1/admin/payments/mix", { params: { query: range } })),
    placeholderData: keepPreviousData,
  });

  return (
    <>
      <PageHeader
        title="Payment mix"
        description="How orders got paid: online before arrival, UPI at the door, UPI to the shop QR, cash, or waived. Dates are IST."
        back={
          <Link href="/payments" className="mb-1 inline-flex items-center gap-1 text-xs text-muted-foreground hover:text-foreground">
            <ArrowLeft className="size-3" /> Payments
          </Link>
        }
      />
      <PageBody>
        <DateRange from={range.from} to={range.to} onChange={(r) => router.replace(`${path}?from=${r.from}&to=${r.to}`, { scroll: false })} />
        {mix.isError && !mix.data ? (
          <ErrorState error={mix.error} onRetry={() => void mix.refetch()} />
        ) : !mix.data ? (
          <Skeleton className="h-72" />
        ) : (
          <div className={mix.isPlaceholderData ? "opacity-60 transition-opacity" : undefined}>
            <p role="status" className="mb-4 text-xs text-muted-foreground">
              {calendarDate(mix.data.from)} to {calendarDate(mix.data.to)}
            </p>
            <MixReport mix={mix.data} />
          </div>
        )}
      </PageBody>
    </>
  );
}

export default function PaymentMixPage() {
  return (
    <Suspense>
      <PaymentMixView />
    </Suspense>
  );
}
