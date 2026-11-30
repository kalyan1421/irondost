"use client";

import { ChevronRight, Clock, MapPin, Package, Zap } from "lucide-react";
import Link from "next/link";
import type { Dictionary } from "@/i18n/en";
import { useI18n } from "@/i18n/i18n-provider";
import type { DriverOrder, ItemUnit } from "@/lib/api/types";
import { calendarDate, istToday, relativeDay, rupees, type Locale } from "@/lib/format";
import { areaLine, legAddress, legWindow, quantitiesByUnit } from "@/lib/jobs";
import { Badge } from "./ui";

/** "Today · 07:00–11:00", or "Mon, 5 Oct · 07:00–11:00" further out. */
export function windowLabel(date: string, slotLabel: string, lang: Locale, t: Dictionary): string {
  const rel = relativeDay(date, istToday());
  return `${rel ? t.common[rel] : calendarDate(date, lang)} · ${slotLabel}`;
}

export function itemsLabel(items: ReadonlyArray<{ unit: ItemUnit; quantity: number }>, t: Dictionary): string {
  return quantitiesByUnit(items)
    .map(({ unit, quantity }) => t.units[unit](quantity))
    .join(" · ");
}

export function JobCard({ order }: { order: DriverOrder }) {
  const { t, lang } = useI18n();
  const w = legWindow(order);
  const items = itemsLabel(order.items, t);
  return (
    <Link
      href={`/order?id=${order.id}`}
      aria-label={t.card.open(order.orderNumber)}
      className="flex items-center gap-3 rounded-2xl border border-border bg-surface p-4 active:bg-surface-soft"
    >
      <div className="flex min-w-0 flex-1 flex-col gap-1.5">
        <div className="flex flex-wrap items-center gap-2">
          <span className="font-mono text-[15px] font-semibold">{order.orderNumber}</span>
          {order.isExpress ? (
            <Badge tone="offer">
              <Zap aria-hidden className="mr-1 size-3.5" />
              {t.common.express}
            </Badge>
          ) : null}
        </div>
        <p className="flex items-center gap-2 text-[15px] font-semibold">
          <Clock aria-hidden className="size-4 shrink-0 text-muted" />
          {windowLabel(w.date, w.slotLabel, lang, t)}
        </p>
        <p className="flex items-center gap-2 text-[15px]">
          <MapPin aria-hidden className="size-4 shrink-0 text-muted" />
          <span className="truncate">{areaLine(legAddress(order))}</span>
        </p>
        {items ? (
          <p className="flex items-center gap-2 text-[15px] text-muted">
            <Package aria-hidden className="size-4 shrink-0" />
            {items}
          </p>
        ) : null}
        {order.amountDuePaise > 0 ? (
          <p className="mt-1 self-start rounded-lg bg-offer-soft px-2.5 py-1 text-[15px] font-bold text-on-offer">
            {t.card.cashToCollect(rupees(order.amountDuePaise))}
          </p>
        ) : null}
      </div>
      <ChevronRight aria-hidden className="size-6 shrink-0 text-muted" />
    </Link>
  );
}
