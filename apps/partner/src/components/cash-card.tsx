"use client";

import { useQueryClient } from "@tanstack/react-query";
import { Banknote, CheckCircle2, Clock, TriangleAlert } from "lucide-react";
import { useState } from "react";
import { useI18n } from "@/i18n/i18n-provider";
import { keys, partnerApi } from "@/lib/api/partner-api";
import type { CashHandover, CashHandoverMethod } from "@/lib/api/types";
import { describeError } from "@/lib/errors";
import { rupees } from "@/lib/format";
import { useCash } from "@/lib/queries";
import { Banner, Button, Card, cx, Sheet } from "./ui";

/**
 * "Cash with you: ₹X" on Today and Done: the cash recorded at deliveries and not handed over yet, a "Hand over ₹X"
 * button with a confirm, then "Waiting for the shop to confirm ₹X" until staff count it in admin. Shows the shop's
 * answer (received, or a different count) for a week. Hidden when there is nothing to say.
 */
export function CashCard() {
  const { t } = useI18n();
  const queryClient = useQueryClient();
  const cash = useCash();
  const [confirming, setConfirming] = useState(false);
  const [sending, setSending] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [sent, setSent] = useState(false);
  const [method, setMethod] = useState<CashHandoverMethod>("CASH");

  if (!cash.data) return null;
  const { cashWithYouPaise, collections, pending, lastDecided, softCapPaise, overCap } = cash.data;
  if (cashWithYouPaise === 0 && pending.length === 0 && !lastDecided && !sent) return null;
  const amount = rupees(cashWithYouPaise);

  async function handOver() {
    setSending(true);
    setError(null);
    try {
      await partnerApi.handOverCash(cashWithYouPaise, method);
      setSent(true);
      setConfirming(false);
    } catch (err) {
      setError(describeError(err, t).message);
    } finally {
      setSending(false);
      void queryClient.invalidateQueries({ queryKey: keys.cash });
    }
  }

  return (
    <Card className="flex flex-col gap-3" role="region" aria-label={t.cash.title}>
      <div className="flex items-center gap-3 rounded-xl bg-offer-soft px-4 py-3 text-on-offer">
        <Banknote aria-hidden className="size-7 shrink-0" />
        <div className="flex flex-col">
          <span className="font-heading text-xl font-bold tabular">{t.cash.withYou(amount)}</span>
          <span className="text-[15px]">{cashWithYouPaise > 0 ? t.cash.fromDeliveries(collections.length) : t.cash.nothing}</span>
        </div>
      </div>

      {overCap && softCapPaise > 0 ? <Banner tone="warning">{t.cash.overCap(rupees(softCapPaise))}</Banner> : null}
      {sent && pending.length > 0 ? <Banner tone="success">{t.cash.sent}</Banner> : null}
      {pending.map((h) => (
        <p key={h.id} className="flex items-center gap-2 text-[15px] font-medium">
          <Clock aria-hidden className="size-5 shrink-0 text-warning" />
          {t.cash.waiting(rupees(h.amountPaise))}
        </p>
      ))}
      {lastDecided ? <Decided handover={lastDecided} /> : null}
      {error ? (
        <p role="alert" className="text-[15px] font-medium text-danger">
          {error}
        </p>
      ) : null}

      {cashWithYouPaise > 0 ? (
        <Button variant="success" onClick={() => setConfirming(true)}>
          {t.cash.handOver(amount)}
        </Button>
      ) : null}

      <Sheet open={confirming} title={t.cash.confirmTitle(amount)} description={method === "UPI" ? t.cash.confirmBodyUpi : t.cash.confirmBody} onClose={() => !sending && setConfirming(false)}>
        <div role="group" aria-label={t.cash.method} className="grid grid-cols-2 gap-2">
          {(["CASH", "UPI"] as const).map((m) => (
            <button
              key={m}
              type="button"
              aria-pressed={method === m}
              disabled={sending}
              onClick={() => setMethod(m)}
              className={cx(
                "min-h-14 rounded-xl border-2 px-3 text-base font-semibold",
                method === m ? "border-primary bg-primary-soft text-primary" : "border-border bg-surface text-text",
              )}
            >
              {m === "CASH" ? t.cash.methodCash : t.cash.methodUpi}
            </button>
          ))}
        </div>
        <ul className="flex flex-col gap-1 text-[15px] tabular">
          {collections.map((c) => (
            <li key={c.paymentId} className="font-mono">
              {t.cash.orderLine(c.orderNumber, rupees(c.amountPaise))}
            </li>
          ))}
        </ul>
        {error ? (
          <p role="alert" className="text-[15px] font-medium text-danger">
            {error}
          </p>
        ) : null}
        <Button variant="success" size="lg" busy={sending} onClick={() => void handOver()}>
          {t.cash.confirmYes}
        </Button>
        <Button variant="ghost" disabled={sending} onClick={() => setConfirming(false)}>
          {t.common.cancel}
        </Button>
      </Sheet>
    </Card>
  );
}

function Decided({ handover }: { handover: CashHandover }) {
  const { t } = useI18n();
  if (handover.status === "RECEIVED") {
    return (
      <p className="flex items-center gap-2 text-[15px] font-medium text-success">
        <CheckCircle2 aria-hidden className="size-5 shrink-0" />
        {t.cash.received(rupees(handover.amountPaise))}
      </p>
    );
  }
  return (
    <p role="alert" className="flex items-center gap-2 text-[15px] font-medium text-danger">
      <TriangleAlert aria-hidden className="size-5 shrink-0" />
      {t.cash.disputed(rupees(handover.receivedAmountPaise ?? 0), rupees(handover.amountPaise))}
    </p>
  );
}
