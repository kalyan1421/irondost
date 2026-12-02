"use client";

import { useMutation, useQueryClient } from "@tanstack/react-query";
import { BellRing, Clock, MapPin, Package, X } from "lucide-react";
import { useRouter } from "next/navigation";
import { useEffect, useMemo, useRef, useState } from "react";
import { useI18n } from "@/i18n/i18n-provider";
import { playNewJobAlert } from "@/lib/alert";
import { ApiError } from "@/lib/api/client";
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

/** The offer is no longer this partner's to answer: its card goes on the next refresh, so the reason must outlive it. */
const GONE_CODES = new Set(["OFFER_TAKEN", "OFFER_EXPIRED", "OFFER_CLOSED", "NOT_FOUND"]);
const isGone = (err: unknown) => err instanceof ApiError && GONE_CODES.has(err.code);

function useRespond(offer: Offer, onDone?: () => void, onGone?: (err: unknown) => void) {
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
    onError: (err) => {
      if (isGone(err)) onGone?.(err);
      void refresh();
    },
  });
  const reject = useMutation({
    mutationFn: () => partnerApi.rejectOffer(offer.offerId),
    onSuccess: async () => {
      await refresh();
      onDone?.();
    },
    onError: (err) => {
      if (isGone(err)) onGone?.(err);
      void refresh();
    },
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

function OfferActions({ offer, onDone, onGone }: { offer: Offer; onDone?: () => void; onGone: (err: unknown) => void }) {
  const { t } = useI18n();
  const { accept, reject, error, busy } = useRespond(offer, onDone, onGone);
  return (
    <div className="flex flex-col gap-3">
      {/* A gone offer's reason is shown by the list or card around it, which stays after this offer leaves. */}
      {error && !isGone(error) ? (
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
  // Why the offer just answered is gone (taken, expired): kept until closed, after its card has left.
  const [gone, setGone] = useState<unknown>(null);
  if (offers.length === 0 && !gone) return null;
  return (
    <section aria-labelledby="new-jobs" className="flex flex-col gap-3">
      <h2 id="new-jobs" className="flex items-center gap-2 px-1 font-heading text-xl font-semibold">
        <BellRing aria-hidden className="size-5 text-warning" />
        {t.today.newJobs}
      </h2>
      {gone ? (
        <div role="alert" className="flex items-center gap-3 rounded-xl bg-danger-soft px-4 py-3 text-[15px] font-medium text-danger">
          <span className="flex-1">{describeError(gone, t).message}</span>
          <button
            type="button"
            onClick={() => setGone(null)}
            aria-label={t.common.close}
            className="-my-2 -mr-2 flex size-12 shrink-0 items-center justify-center rounded-full active:bg-black/10"
          >
            <X aria-hidden className="size-5" />
          </button>
        </div>
      ) : null}
      {offers.map((o) => (
        <div key={o.offerId} className="flex flex-col gap-4 rounded-2xl border-2 border-offer bg-offer-soft p-4">
          <OfferDetails offer={o} now={now} />
          <OfferActions offer={o} onGone={setGone} />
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
  // Why the offer just answered is gone (taken, expired): the card stays to say so until the partner closes it.
  const [gone, setGone] = useState<unknown>(null);

  useEffect(() => {
    const fresh = offers.filter((o) => !seen.current.has(o.offerId));
    if (fresh.length === 0) return;
    for (const o of fresh) seen.current.add(o.offerId);
    playNewJobAlert();
  }, [offers]);

  const current = offers.find((o) => !dismissed.has(o.offerId));

  if (gone) {
    return (
      <div role="dialog" aria-modal="true" aria-labelledby="offer-title" className="pb-safe fixed inset-0 z-40 flex flex-col bg-surface">
        <div className="flex items-center bg-offer px-4 py-3 text-on-offer">
          <h2 id="offer-title" className="flex items-center gap-2 font-heading text-2xl font-bold">
            <BellRing aria-hidden className="size-6" />
            {t.offer.newJob}
          </h2>
        </div>
        <div className="mx-auto flex w-full max-w-md flex-1 flex-col justify-between gap-6 p-5">
          <p role="alert" className="rounded-xl bg-danger-soft px-4 py-3 text-lg font-medium text-danger">
            {describeError(gone, t).message}
          </p>
          <Button size="lg" onClick={() => setGone(null)}>
            {t.common.close}
          </Button>
        </div>
      </div>
    );
  }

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
          <OfferActions key={current.offerId} offer={current} onDone={close} onGone={setGone} />
          <Button variant="ghost" onClick={close}>
            {t.offer.later}
          </Button>
        </div>
      </div>
    </div>
  );
}
