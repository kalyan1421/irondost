"use client";

import { useMutation, useQueryClient } from "@tanstack/react-query";
import { BellRing, Clock, MapPin, Package, X } from "lucide-react";
import { useRouter } from "next/navigation";
import { useEffect, useMemo, useRef, useState } from "react";
import { useI18n } from "@/i18n/i18n-provider";
import { playNewJobAlert } from "@/lib/alert";
import { keys, partnerApi } from "@/lib/api/partner-api";
import type { Offer } from "@/lib/api/types";
import { describeError } from "@/lib/errors";
import { countdown, rupees } from "@/lib/format";
import { useOffers } from "@/lib/queries";
import { windowLabel } from "./job-card";
import { Badge, Button, cx } from "./ui";

/** Pending offers that have not expired, re-checked every second while there are any. */
function useLiveOffers(): { offers: Offer[]; now: number } {
  const { data } = useOffers();
  const [now, setNow] = useState(() => Date.now());
  const hasAny = (data?.length ?? 0) > 0;
  useEffect(() => {
    if (!hasAny) return;
    const timer = setInterval(() => setNow(Date.now()), 1000);
    return () => clearInterval(timer);
  }, [hasAny]);
  const offers = useMemo(() => (data ?? []).filter((o) => new Date(o.expiresAt).getTime() > now), [data, now]);
  return { offers, now };
}

function useRespond(offer: Offer, onDone?: () => void) {
  const queryClient = useQueryClient();
  const router = useRouter();
  const refresh = () =>
    Promise.all([
      queryClient.invalidateQueries({ queryKey: keys.offers }),
      queryClient.invalidateQueries({ queryKey: keys.activeTasks }),
    ]);
  const accept = useMutation({
    mutationFn: () => partnerApi.acceptOffer(offer.offerId),
    onSuccess: async (order) => {
      await refresh();
      onDone?.();
      router.push(`/order?id=${order.id}`);
    },
    onError: () => void refresh(),
  });
  const reject = useMutation({
    mutationFn: () => partnerApi.rejectOffer(offer.offerId),
    onSuccess: async () => {
      await refresh();
      onDone?.();
    },
    onError: () => void refresh(),
  });
  return { accept, reject, error: accept.error ?? reject.error, busy: accept.isPending || reject.isPending };
}

function OfferDetails({ offer, now, large }: { offer: Offer; now: number; large?: boolean }) {
  const { t, lang } = useI18n();
  const msLeft = new Date(offer.expiresAt).getTime() - now;
  return (
    <div className="flex flex-col gap-2">
      <div className="flex flex-wrap items-center gap-2">
        <Badge tone={offer.leg === "PICKUP" ? "primary" : "success"}>
          {offer.leg === "PICKUP" ? t.offer.pickup : t.offer.delivery}
        </Badge>
        <span className="font-mono text-[15px] font-semibold">{offer.orderNumber}</span>
        <span
          role="timer"
          aria-live="off"
          className={cx("ml-auto rounded-full px-2.5 py-0.5 text-sm font-bold tabular", msLeft < 30_000 ? "bg-danger-soft text-danger" : "bg-surface-soft text-text")}
        >
          {t.offer.expiresIn(countdown(msLeft))}
        </span>
      </div>
      <div className="flex items-start gap-2">
        <MapPin aria-hidden className="mt-0.5 size-5 shrink-0 text-muted" />
        <p className="flex flex-col">
          <span className={cx("font-semibold", large ? "text-xl" : "text-[15px]")}>{offer.area}</span>
          {offer.distanceKm != null ? (
            <span className="text-[15px] text-muted">{t.offer.distance(offer.distanceKm.toFixed(1))}</span>
          ) : null}
        </p>
      </div>
      <p className={cx("flex items-center gap-2", large ? "text-lg" : "text-[15px]")}>
        <Clock aria-hidden className="size-5 shrink-0 text-muted" />
        {windowLabel(offer.date, offer.slotLabel, lang, t)}
      </p>
      <p className="flex items-center gap-2 text-[15px] text-muted">
        <Package aria-hidden className="size-5 shrink-0" />
        {t.units.PIECE(offer.itemCount)} · {rupees(offer.totalPaise)} · {t.order.method[offer.paymentMethod]}
      </p>
    </div>
  );
}

function OfferActions({ offer, onDone }: { offer: Offer; onDone?: () => void }) {
  const { t } = useI18n();
  const { accept, reject, error, busy } = useRespond(offer, onDone);
  return (
    <div className="flex flex-col gap-3">
      {error ? (
        <p role="alert" className="text-[15px] font-medium text-danger">
          {describeError(error, t).message}
        </p>
      ) : null}
      <div className="grid grid-cols-2 gap-3">
        <Button variant="danger" size="lg" busy={reject.isPending} disabled={busy} onClick={() => reject.mutate()}>
          {t.offer.reject}
        </Button>
        <Button variant="success" size="lg" busy={accept.isPending} disabled={busy} onClick={() => accept.mutate()}>
          {t.offer.accept}
        </Button>
      </div>
    </div>
  );
}

/** Pending offers on Today, under the switch. */
export function OfferList() {
  const { t } = useI18n();
  const { offers, now } = useLiveOffers();
  if (offers.length === 0) return null;
  return (
    <section aria-labelledby="new-jobs" className="flex flex-col gap-3">
      <h2 id="new-jobs" className="flex items-center gap-2 px-1 font-heading text-xl font-semibold">
        <BellRing aria-hidden className="size-5 text-warning" />
        {t.today.newJobs}
      </h2>
      {offers.map((o) => (
        <div key={o.offerId} className="flex flex-col gap-4 rounded-2xl border-2 border-offer bg-offer-soft p-4">
          <OfferDetails offer={o} now={now} />
          <OfferActions offer={o} />
        </div>
      ))}
    </section>
  );
}

/**
 * The full-screen New job card. It opens for each offer the partner has not seen yet, with a sound and a vibration;
 * "See later" closes it and the offer stays on Today until it expires.
 */
export function OfferOverlay() {
  const { t } = useI18n();
  const { offers, now } = useLiveOffers();
  const seen = useRef(new Set<string>());
  const [dismissed, setDismissed] = useState<ReadonlySet<string>>(new Set());

  useEffect(() => {
    const fresh = offers.filter((o) => !seen.current.has(o.offerId));
    if (fresh.length === 0) return;
    for (const o of fresh) seen.current.add(o.offerId);
    playNewJobAlert();
  }, [offers]);

  const current = offers.find((o) => !dismissed.has(o.offerId));
  if (!current) return null;
  const close = () => setDismissed((d) => new Set(d).add(current.offerId));

  return (
    <div
      role="dialog"
      aria-modal="true"
      aria-labelledby="offer-title"
      className="pb-safe fixed inset-0 z-40 flex flex-col bg-surface"
    >
      <div className="flex items-center justify-between bg-offer px-4 py-3 text-on-offer">
        <h2 id="offer-title" className="flex items-center gap-2 font-heading text-2xl font-bold">
          <BellRing aria-hidden className="size-6" />
          {t.offer.newJob}
        </h2>
        <button
          type="button"
          onClick={close}
          aria-label={t.offer.later}
          className="flex size-12 items-center justify-center rounded-full active:bg-black/10"
        >
          <X aria-hidden className="size-6" />
        </button>
      </div>
      <div className="mx-auto flex w-full max-w-md flex-1 flex-col justify-between gap-6 p-5">
        <OfferDetails offer={current} now={now} large />
        <div className="flex flex-col gap-3">
          <OfferActions key={current.offerId} offer={current} onDone={close} />
          <Button variant="ghost" onClick={close}>
            {t.offer.later}
          </Button>
        </div>
      </div>
    </div>
  );
}
