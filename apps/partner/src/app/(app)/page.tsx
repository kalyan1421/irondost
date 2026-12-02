"use client";

import { Inbox } from "lucide-react";
import { CashCard } from "@/components/cash-card";
import { JobCard } from "@/components/job-card";
import { LocationBanner } from "@/components/location-explainer";
import { OfferList } from "@/components/offers";
import { OnlineSwitch } from "@/components/online-switch";
import { Banner, Button, SectionTitle, Spinner } from "@/components/ui";
import { useI18n } from "@/i18n/i18n-provider";
import type { DriverOrder } from "@/lib/api/types";
import { useAuth } from "@/lib/auth/auth-provider";
import { describeError } from "@/lib/errors";
import { splitSections } from "@/lib/jobs";
import { useOnline } from "@/lib/online";
import { useActiveTasks } from "@/lib/queries";
import { useRealtime } from "@/lib/realtime";

function Section({ title, empty, orders }: { title: string; empty: string; orders: DriverOrder[] }) {
  return (
    <section className="flex flex-col gap-3">
      <SectionTitle count={orders.length}>{title}</SectionTitle>
      {orders.length === 0 ? (
        <p className="px-1 text-[15px] text-muted">{empty}</p>
      ) : (
        <ul className="flex flex-col gap-3">
          {orders.map((o) => (
            <li key={o.id}>
              <JobCard order={o} />
            </li>
          ))}
        </ul>
      )}
    </section>
  );
}

export default function TodayPage() {
  const { t } = useI18n();
  const { user } = useAuth();
  const { isOnline } = useOnline();
  const { connected } = useRealtime();
  const tasks = useActiveTasks();
  const { pickups, deliveries } = splitSections(tasks.data ?? []);
  const nothing = pickups.length === 0 && deliveries.length === 0;

  return (
    <div className="flex flex-col gap-5">
      <header className="flex items-center gap-3">
        {/* eslint-disable-next-line @next/next/no-img-element -- a static export has no image optimiser */}
        <img src="/brand/irondost-mark-small.svg" alt="" width={44} height={26} />
        <h1 className="font-heading text-2xl font-bold">
          {user?.name ? t.today.greeting(user.name.split(" ")[0]) : t.today.title}
        </h1>
      </header>

      <OnlineSwitch />
      <LocationBanner />
      {!connected && tasks.isSuccess ? <Banner tone="info">{t.today.liveOff}</Banner> : null}

      <OfferList />
      <CashCard />

      {tasks.isPending ? (
        <Spinner label={t.common.loading} />
      ) : tasks.isError ? (
        <div className="flex flex-col gap-3">
          <Banner tone="danger" role="alert">
            {describeError(tasks.error, t).message}
          </Banner>
          <Button variant="secondary" onClick={() => void tasks.refetch()}>
            {t.common.retry}
          </Button>
        </div>
      ) : nothing ? (
        <div className="flex flex-col items-center gap-2 rounded-2xl border border-dashed border-border-strong bg-surface px-6 py-10 text-center">
          <Inbox aria-hidden className="size-10 text-muted" />
          <p className="font-heading text-lg font-semibold">{t.today.emptyTitle}</p>
          <p className="text-[15px] text-muted">{isOnline ? t.today.emptyOnline : t.today.emptyOffline}</p>
        </div>
      ) : (
        <>
          <Section title={t.today.pickups} empty={t.today.noPickups} orders={pickups} />
          <Section title={t.today.deliveries} empty={t.today.noDeliveries} orders={deliveries} />
        </>
      )}
    </div>
  );
}
