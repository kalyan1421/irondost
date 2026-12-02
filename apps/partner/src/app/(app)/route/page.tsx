"use client";

import { CheckCircle2, Clock, Map as MapIcon, MapPinOff, Navigation } from "lucide-react";
import Link from "next/link";
import { useState } from "react";
import { Badge, Banner, Button, LinkButton, SectionTitle, Spinner } from "@/components/ui";
import { useI18n } from "@/i18n/i18n-provider";
import type { RouteStop } from "@/lib/api/types";
import { describeError } from "@/lib/errors";
import { addDays, calendarDate, istToday, relativeDay } from "@/lib/format";
import { useRoute } from "@/lib/queries";
import { routeUrls, stopDirectionsUrl } from "@/lib/route";

function StopRow({ stop }: { stop: RouteStop }) {
  const { t } = useI18n();
  const pinned = stop.latitude != null && stop.longitude != null;
  return (
    <li className="flex flex-col gap-2 rounded-2xl border border-border bg-surface p-4">
      <div className="flex items-center gap-3">
        {stop.sequence != null ? (
          <span
            aria-label={t.route.stop(stop.sequence)}
            className="flex size-9 shrink-0 items-center justify-center rounded-full bg-primary font-heading text-lg font-bold text-on-primary tabular"
          >
            {stop.sequence}
          </span>
        ) : (
          <CheckCircle2 aria-hidden className="size-7 shrink-0 text-success" />
        )}
        <Link href={`/order?id=${stop.orderId}`} aria-label={t.route.openOrder(stop.orderNumber)} className="min-w-0 flex-1">
          <span className="font-mono text-[15px] font-semibold">{stop.orderNumber}</span>
        </Link>
        <Badge tone={stop.kind === "PICKUP" ? "primary" : "success"}>{stop.kind === "PICKUP" ? t.offer.pickup : t.offer.delivery}</Badge>
      </div>
      <p className="flex items-center gap-2 text-[15px] font-semibold">
        <Clock aria-hidden className="size-4 shrink-0 text-muted" />
        {stop.slotLabel}
      </p>
      <p className="text-[15px]">{stop.done ? stop.area : stop.address}</p>
      {!stop.done && !pinned ? (
        <p className="flex items-center gap-2 text-[13px] font-semibold text-warning">
          <MapPinOff aria-hidden className="size-4 shrink-0" />
          {t.route.noPin}
        </p>
      ) : null}
      {!stop.done ? (
        <LinkButton
          href={stopDirectionsUrl(stop)}
          target="_blank"
          rel="noopener noreferrer"
          aria-label={t.route.directionsTo(stop.sequence ?? 0, stop.orderNumber)}
        >
          <Navigation aria-hidden className="size-5" />
          {t.route.directions}
        </LinkButton>
      ) : null}
    </li>
  );
}

/** The day's stops in the order to visit them (GET /driver/route), each with one-tap directions, and the whole route. */
export default function RoutePage() {
  const { t, lang } = useI18n();
  const today = istToday();
  const [date, setDate] = useState(today);
  const route = useRoute(date);
  const rel = relativeDay(date, today);

  const stops = route.data?.stops ?? [];
  const todo = stops.filter((s) => !s.done);
  const pinned = todo.filter((s) => s.latitude != null && s.longitude != null);
  const unpinned = todo.filter((s) => s.latitude == null || s.longitude == null);
  const finished = stops.filter((s) => s.done);
  const links = routeUrls(todo);
  const origin = route.data?.origin;

  return (
    <div className="flex flex-col gap-5">
      <h1 className="font-heading text-2xl font-bold">{t.route.title}</h1>
      <div className="flex flex-col gap-1.5">
        <label htmlFor="route-date" className="px-1 text-[13px] font-semibold text-muted">
          {t.route.pickDate}: {rel ? t.common[rel] : calendarDate(date, lang)}
        </label>
        <input
          id="route-date"
          type="date"
          min={addDays(today, -7)}
          max={addDays(today, 30)}
          value={date}
          onChange={(e) => setDate(e.target.value || today)}
          className="h-12 w-full rounded-xl border-2 border-border-strong bg-surface px-3 text-base font-semibold"
        />
      </div>

      {route.isPending ? (
        <Spinner label={t.common.loading} />
      ) : route.isError ? (
        <div className="flex flex-col gap-3">
          <Banner tone="danger" role="alert">
            {describeError(route.error, t).message}
          </Banner>
          <Button variant="secondary" onClick={() => void route.refetch()}>
            {t.common.retry}
          </Button>
        </div>
      ) : stops.length === 0 ? (
        <p className="px-1 text-[15px] text-muted">{t.route.empty}</p>
      ) : (
        <>
          {todo.length > 0 ? (
            <section className="flex flex-col gap-3">
              <p className="px-1 text-[15px] text-muted">
                {origin === "PARTNER" ? t.route.fromYou : origin === "HUB" ? t.route.fromHub : t.route.fromNowhere}
              </p>
              {links.map((href, i) => (
                <LinkButton key={href} variant="primary" href={href} target="_blank" rel="noopener noreferrer">
                  <MapIcon aria-hidden className="size-5" />
                  {links.length === 1 ? t.route.openAll : t.route.openPart(i + 1, links.length)}
                </LinkButton>
              ))}
              <ol className="flex flex-col gap-3">
                {pinned.map((s) => (
                  <StopRow key={`${s.orderId}-${s.kind}`} stop={s} />
                ))}
              </ol>
              {unpinned.length > 0 ? (
                <>
                  <Banner tone="warning">{t.route.noPinNote}</Banner>
                  <ol className="flex flex-col gap-3">
                    {unpinned.map((s) => (
                      <StopRow key={`${s.orderId}-${s.kind}`} stop={s} />
                    ))}
                  </ol>
                </>
              ) : null}
            </section>
          ) : null}
          {finished.length > 0 ? (
            <section className="flex flex-col gap-3">
              <SectionTitle count={finished.length}>{t.route.finished}</SectionTitle>
              <ul className="flex flex-col gap-3">
                {finished.map((s) => (
                  <StopRow key={`${s.orderId}-${s.kind}`} stop={s} />
                ))}
              </ul>
            </section>
          ) : null}
        </>
      )}
    </div>
  );
}
