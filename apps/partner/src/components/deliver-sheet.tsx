"use client";

import { Phone } from "lucide-react";
import { useState } from "react";
import { useI18n } from "@/i18n/i18n-provider";
import type { DeliverRequest } from "@/lib/api/types";
import { describeError, type ErrorView } from "@/lib/errors";
import { rupees, telHref } from "@/lib/format";
import { Button, LinkButton, Sheet } from "./ui";

/**
 * Delivered: the customer's 4-digit code, then "Cash collected ₹X?" when money is due, then submit.
 * A wrong code comes back as 422 DELIVERY_CODE_WRONG with the tries left; five wrong codes lock it (423).
 */
export function DeliverSheet({
  open,
  orderNumber,
  amountDuePaise,
  supportPhone,
  submit,
  onClose,
}: {
  open: boolean;
  orderNumber: string;
  amountDuePaise: number;
  supportPhone: string;
  submit: (body: DeliverRequest) => Promise<unknown>;
  onClose: () => void;
}) {
  const { t } = useI18n();
  const [step, setStep] = useState<"code" | "cash">("code");
  const [code, setCode] = useState("");
  const [sending, setSending] = useState(false);
  const [error, setError] = useState<ErrorView | null>(null);
  const locked = error?.code === "DELIVERY_CODE_LOCKED";
  const due = amountDuePaise > 0;

  function close() {
    if (sending) return;
    setStep("code");
    setCode("");
    setError(null);
    onClose();
  }

  async function send(collectedCash?: boolean) {
    setSending(true);
    setError(null);
    try {
      await submit({ code, ...(collectedCash === undefined ? {} : { collectedCash }) });
      setStep("code");
      setCode("");
      onClose();
    } catch (err) {
      const view = describeError(err, t);
      setError(view);
      if (view.code === "DELIVERY_CODE_WRONG") {
        setStep("code");
        setCode("");
      }
    } finally {
      setSending(false);
    }
  }

  function onCodeSubmit(e: React.FormEvent) {
    e.preventDefault();
    if (code.length !== 4 || sending) return;
    if (due) {
      setError(null);
      setStep("cash");
    } else {
      void send();
    }
  }

  const errorBlock = error ? (
    <div role="alert" className="flex flex-col gap-3 rounded-xl bg-danger-soft px-4 py-3 text-[15px] font-medium text-danger">
      {error.message}
      {error.callShop ? (
        <LinkButton variant="danger" href={telHref(supportPhone)}>
          <Phone aria-hidden className="size-5" />
          {t.common.callShop} · {supportPhone}
        </LinkButton>
      ) : null}
    </div>
  ) : null;

  if (step === "cash" && !locked) {
    return (
      <Sheet open={open} title={t.deliver.cashTitle(rupees(amountDuePaise))} description={orderNumber} onClose={close}>
        {errorBlock}
        <Button variant="success" size="lg" busy={sending} onClick={() => void send(true)}>
          {t.deliver.cashYes}
        </Button>
        <Button variant="secondary" disabled={sending} onClick={() => void send(false)}>
          {t.deliver.cashNo}
        </Button>
        <Button variant="ghost" disabled={sending} onClick={() => setStep("code")}>
          {t.common.back}
        </Button>
      </Sheet>
    );
  }

  return (
    <Sheet open={open} title={t.deliver.codeTitle} description={t.deliver.codeHelp} onClose={close}>
      <form onSubmit={onCodeSubmit} className="flex flex-col gap-3">
        <label htmlFor="delivery-code" className="text-[13px] font-semibold text-muted">
          {t.deliver.codeLabel}
        </label>
        <input
          id="delivery-code"
          // A text input with a numeric keypad: type="number" drops leading zeros and shows spinners.
          type="text"
          inputMode="numeric"
          pattern="[0-9]*"
          autoComplete="off"
          maxLength={4}
          // The partner opened this sheet to type the code.
          autoFocus
          disabled={locked || sending}
          value={code}
          onChange={(e) => setCode(e.target.value.replace(/\D/g, "").slice(0, 4))}
          aria-invalid={error?.code === "DELIVERY_CODE_WRONG" || undefined}
          className="h-16 w-full rounded-xl border-2 border-border-strong bg-surface text-center font-mono text-3xl font-bold tracking-[0.6em] tabular focus:border-primary disabled:bg-surface-soft"
        />
        {errorBlock}
        {!locked ? (
          <Button type="submit" size="lg" busy={sending && !due} disabled={code.length !== 4}>
            {due ? t.deliver.next : t.deliver.submit}
          </Button>
        ) : null}
        <Button variant="ghost" disabled={sending} onClick={close}>
          {locked ? t.common.close : t.common.cancel}
        </Button>
      </form>
    </Sheet>
  );
}
