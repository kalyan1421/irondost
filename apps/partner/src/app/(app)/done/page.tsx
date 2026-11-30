"use client";

import { Banknote, CheckCircle2 } from "lucide-react";
import { useState } from "react";
import { Badge, Banner, Button, Card, SectionTitle, Spinner } from "@/components/ui";
import { useI18n } from "@/i18n/i18n-provider";
import { describeError } from "@/lib/errors";
import { calendarDate, istToday, relativeDay, rupees, timeOfDay } from "@/lib/format";
import { useHistoryTasks, useSummary } from "@/lib/queries";

function Stat({ label, value }: { label: string; value: string | number }) {
  return (
    <div className="flex flex-col items-center rounded-xl bg-surface-soft px-2 py-3">
      <span className="font-heading text-3xl font-bold tabular">{value}</span>
      <span className="text-[13px] font-semibold text-muted">{label}</span>
    </div>
  );
}

function Summary({ date }: { date: string }) {
  const { t, lang } = useI18n();
  const summary = useSummary(date);

  if (summary.isPending) return <Spinner label={t.common.loading} />;
  if (summary.isError) {
    return (
      <div className="flex flex-col gap-3">
        <Banner tone="danger" role="alert">
          {describeError(summary.error, t).message}
        </Banner>
        <Button variant="secondary" onClick={() => void summary.refetch()}>
          {t.common.retry}
        </Button>
      </div>
    );
  }

  const s = summary.data;
  return (
    <>
      <Card className="flex flex-col gap-4">
        <div className="grid grid-cols-2 gap-3">
          <Stat label={t.done.pickups} value={s.pickupsDone} />
          <Stat label={t.done.deliveries} value={s.deliveriesDone} />
        </div>
        <div className="flex items-center gap-3 rounded-xl bg-offer-soft px-4 py-3 text-on-offer">
          <Banknote aria-hidden className="size-7 shrink-0" />
          <div className="flex flex-col">
            <span className="text-[13px] font-semibold">{t.done.cash}</span>
            <span className="font-heading text-2xl font-bold tabular">{rupees(s.cashCollectedPaise)}</span>
            <span className="text-[15px]">
              {s.cashCollectedPaise > 0 ? t.done.handOver(rupees(s.cashCollectedPaise)) : t.done.nothingToHandOver}
            </span>
          </div>
        </div>
      </Card>

      <section className="flex flex-col gap-3">
        <SectionTitle count={s.jobs.length}>{t.done.jobs}</SectionTitle>
        {s.jobs.length === 0 ? (
          <p className="px-1 text-[15px] text-muted">{t.done.noJobs}</p>
        ) : (
          <ul className="flex flex-col divide-y divide-border rounded-2xl border border-border bg-surface">
            {s.jobs.map((j) => (
              <li key={`${j.orderId}-${j.leg}`} className="flex items-center gap-3 px-4 py-3">
                <CheckCircle2 aria-hidden className="size-5 shrink-0 text-success" />
                <div className="flex min-w-0 flex-1 flex-col">
                  <span className="font-mono text-[15px] font-semibold">{j.orderNumber}</span>
                  <span className="text-[13px] text-muted tabular">{timeOfDay(j.doneAt, lang)}</span>
                </div>
                <div className="flex flex-col items-end gap-1">
                  <Badge tone={j.leg === "PICKUP" ? "primary" : "success"}>
                    {j.leg === "PICKUP" ? t.offer.pickup : t.offer.delivery}
                  </Badge>
                  {j.cashCollectedPaise > 0 ? (
                    <span className="text-[13px] font-semibold tabular">{t.done.cashLine(rupees(j.cashCollectedPaise))}</span>
                  ) : null}
                </div>
              </li>
            ))}
          </ul>
        )}
      </section>
    </>
  );
}

/** Past orders (tasks?scope=history). No customer phone or address here: those are for active jobs only. */
function History() {
  const { t, lang } = useI18n();
  const history = useHistoryTasks();
  if (history.isPending) return <Spinner label={t.common.loading} />;
  if (history.isError) {
    return (
      <Banner tone="danger" role="alert">
        {describeError(history.error, t).message}
      </Banner>
    );
  }
  return (
    <section className="flex flex-col gap-3">
      <SectionTitle>{t.done.history}</SectionTitle>
      {history.data.length === 0 ? (
        <p className="px-1 text-[15px] text-muted">{t.done.noHistory}</p>
      ) : (
        <ul className="flex flex-col divide-y divide-border rounded-2xl border border-border bg-surface">
          {history.data.map((o) => {
            const when = o.deliveredAt ?? o.pickedUpAt ?? o.updatedAt;
            return (
              <li key={o.id} className="flex items-center justify-between gap-3 px-4 py-3">
                <div className="flex flex-col">
                  <span className="font-mono text-[15px] font-semibold">{o.orderNumber}</span>
                  <span className="text-[13px] text-muted">{calendarDate(istToday(new Date(when)), lang)}</span>
                </div>
                <span className="text-right text-[13px] font-semibold text-muted">{t.order.status[o.status]}</span>
              </li>
            );
          })}
        </ul>
      )}
    </section>
  );
}

export default function DonePage() {
  const { t, lang } = useI18n();
  const today = istToday();
  const [date, setDate] = useState(today);
  const rel = relativeDay(date, today);

  return (
    <div className="flex flex-col gap-5">
      <h1 className="font-heading text-2xl font-bold">{t.done.title}</h1>
      <div className="flex flex-col gap-1.5">
        <label htmlFor="done-date" className="px-1 text-[13px] font-semibold text-muted">
          {t.done.pickDate}: {rel ? t.common[rel] : calendarDate(date, lang)}
        </label>
        <input
          id="done-date"
          type="date"
          max={today}
          value={date}
          onChange={(e) => setDate(e.target.value || today)}
          className="h-12 w-full rounded-xl border-2 border-border-strong bg-surface px-3 text-base font-semibold"
        />
      </div>
      <Summary date={date} />
      <History />
    </div>
  );
}
