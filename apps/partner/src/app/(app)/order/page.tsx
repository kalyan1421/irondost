"use client";

import { useQueryClient } from "@tanstack/react-query";
import { ArrowLeft, Navigation, Phone, Zap } from "lucide-react";
import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { Suspense, useCallback, useState } from "react";
import { DeliverSheet } from "@/components/deliver-sheet";
import { PickupStep } from "@/components/pickup-step";
import { itemsLabel, windowLabel } from "@/components/job-card";
import { Badge, Banner, Button, Card, LinkButton, Sheet, Spinner } from "@/components/ui";
import { useI18n } from "@/i18n/i18n-provider";
import { keys, partnerApi } from "@/lib/api/partner-api";
import type { DeliverRequest, DriverOrder } from "@/lib/api/types";
import { useAuth } from "@/lib/auth/auth-provider";
import { describeError, type ErrorView } from "@/lib/errors";
import { phone, rupees, telHref } from "@/lib/format";
import { directionsUrl, legAddress, legOf, legWindow, nextStep, pickupBlock, type NextStep, type PickupBlock } from "@/lib/jobs";
import { useOrder, useSupportPhone } from "@/lib/queries";

const STEP_CALL: Record<Exclude<NextStep, "delivered">, (id: string) => Promise<DriverOrder>> = {
  "picked-up": partnerApi.pickedUp,
  "at-workshop": partnerApi.atWorkshop,
  "out-for-delivery": partnerApi.outForDelivery,
};

function Row({ label, children }: { label: string; children: React.ReactNode }) {
  return (
    <Card className="flex flex-col gap-2">
      <h2 className="text-[13px] font-semibold uppercase tracking-wide text-muted">{label}</h2>
      {children}
    </Card>
  );
}

function OrderView({ id }: { id: string }) {
  const { t, lang } = useI18n();
  const { user } = useAuth();
  const queryClient = useQueryClient();
  const supportPhone = useSupportPhone();
  const query = useOrder(id);
  const [confirming, setConfirming] = useState(false);
  const [delivering, setDelivering] = useState(false);
  const [sending, setSending] = useState(false);
  const [stepError, setStepError] = useState<ErrorView | null>(null);
  const [doneMessage, setDoneMessage] = useState<string | null>(null);
  const [itemsDirty, setItemsDirty] = useState(false);
  const onItemsDirtyChange = useCallback((dirty: boolean) => setItemsDirty(dirty), []);

  if (query.isPending) return <Spinner label={t.common.loading} />;
  if (query.isError) {
    const view = describeError(query.error, t);
    return (
      <div className="flex flex-col gap-3">
        <Banner tone="danger" role="alert">
          {view.code === "NOT_FOUND" ? t.order.notFound : view.message}
        </Banner>
        <Button variant="secondary" onClick={() => void query.refetch()}>
          {t.common.retry}
        </Button>
      </div>
    );
  }

  const order = query.data;
  const step = nextStep(order, user?.id);
  const leg = legOf(order.status);
  const address = legAddress(order);
  const w = legWindow(order);
  const active = step !== null;
  const contactName = address.contactName || order.customer?.name || t.order.customer;
  const contactPhone = address.contactPhone || order.customer?.phone || null;
  const locked = step === "delivered" && order.deliveryCodeLocked === true;
  // At the door: photos and items above the button, which waits for a photo and the customer's OK on a higher total.
  const atDoor = step === "picked-up";
  const block = atDoor ? pickupBlock(order, itemsDirty) : null;
  const blockReason: Record<PickupBlock, string> = {
    photo: t.pickup.blockedPhoto,
    approval: t.pickup.blockedApproval,
    draft: t.pickup.blockedDraft,
  };

  async function afterStep(updated: DriverOrder, done: NextStep) {
    queryClient.setQueryData(keys.order(id), updated);
    await Promise.all([
      queryClient.invalidateQueries({ queryKey: keys.activeTasks }),
      queryClient.invalidateQueries({ queryKey: keys.historyTasks }),
      queryClient.invalidateQueries({ queryKey: keys.summaryAll }),
      queryClient.invalidateQueries({ queryKey: keys.cash }),
      queryClient.invalidateQueries({ queryKey: ["route"] }),
    ]);
    setDoneMessage(t.steps.done[done]);
  }

  async function runStep() {
    if (!step || step === "delivered") return;
    setSending(true);
    setStepError(null);
    try {
      await afterStep(await STEP_CALL[step](id), step);
      setConfirming(false);
    } catch (err) {
      setStepError(describeError(err, t));
      setConfirming(false);
      void query.refetch();
    } finally {
      setSending(false);
    }
  }

  async function deliver(body: DeliverRequest) {
    try {
      await afterStep(await partnerApi.delivered(id, body), "delivered");
    } catch (err) {
      // A lock shows on the page too, once the order is re-read.
      void query.refetch();
      throw err;
    }
  }

  return (
    <div className={block ? "flex flex-col gap-4 pb-36" : "flex flex-col gap-4 pb-24"}>
      <header className="flex items-center gap-2">
        <Link
          href="/"
          aria-label={t.common.back}
          className="-ml-2 flex size-12 items-center justify-center rounded-full active:bg-surface-soft"
        >
          <ArrowLeft aria-hidden className="size-6" />
        </Link>
        <div className="flex min-w-0 flex-col">
          <h1 className="font-mono text-xl font-bold">{order.orderNumber}</h1>
          <p className="text-[15px] text-muted">{t.order.status[order.status]}</p>
        </div>
        <div className="ml-auto flex flex-wrap justify-end gap-1.5">
          {leg ? <Badge tone={leg === "PICKUP" ? "primary" : "success"}>{leg === "PICKUP" ? t.order.pickupLeg : t.order.deliveryLeg}</Badge> : null}
          {order.isExpress ? (
            <Badge tone="offer">
              <Zap aria-hidden className="mr-1 size-3.5" />
              {t.common.express}
            </Badge>
          ) : null}
        </div>
      </header>

      {doneMessage ? <Banner tone="success">{doneMessage}</Banner> : null}

      <p className="px-1 text-lg font-semibold">{windowLabel(w.date, w.slotLabel, lang, t)}</p>

      {active ? (
        <Row label={t.order.customer}>
          <p className="text-lg font-semibold">{contactName}</p>
          {contactPhone ? (
            <>
              <p className="text-[15px] text-muted tabular">{phone(contactPhone)}</p>
              <LinkButton href={telHref(contactPhone)} aria-label={t.order.callLabel(contactName)}>
                <Phone aria-hidden className="size-5" />
                {t.order.call}
              </LinkButton>
            </>
          ) : null}
        </Row>
      ) : null}

      <Row label={t.order.address}>
        <p className="text-[15px] leading-snug">{address.formatted}</p>
        {address.landmark ? <p className="text-[15px] font-medium">{t.order.landmark(address.landmark)}</p> : null}
        {active ? (
          <LinkButton href={directionsUrl(address)} target="_blank" rel="noopener noreferrer" aria-label={t.order.directionsLabel}>
            <Navigation aria-hidden className="size-5" />
            {t.order.directions}
          </LinkButton>
        ) : null}
      </Row>

      {order.instructions ? (
        <Row label={t.order.instructions}>
          <p className="whitespace-pre-line text-[15px]">{order.instructions}</p>
        </Row>
      ) : null}

      {atDoor ? (
        <PickupStep order={order} onItemsDirtyChange={onItemsDirtyChange} />
      ) : (
        <Row label={`${t.order.items} · ${itemsLabel(order.items, t)}`}>
          <ul className="flex flex-col divide-y divide-border">
            {order.items.map((item) => (
              <li key={item.id} className="flex items-baseline justify-between gap-3 py-2 text-[15px]">
                <span>{item.name}</span>
                <span className="shrink-0 font-semibold tabular">{t.units[item.unit](item.quantity)}</span>
              </li>
            ))}
          </ul>
        </Row>
      )}

      <Row label={t.order.payment}>
        <p className="text-[15px]">
          {t.order.method[order.paymentMethod]} · {rupees(order.totalPaise)}
        </p>
        {order.amountDuePaise > 0 ? (
          <p className="self-start rounded-lg bg-offer-soft px-2.5 py-1 text-lg font-bold text-on-offer">
            {order.paymentMethod === "COD" ? t.order.cashDue(rupees(order.amountDuePaise)) : t.order.payLater(rupees(order.amountDuePaise))}
          </p>
        ) : (
          <p className="text-[15px] font-semibold text-success">
            {order.paymentMethod === "ONLINE" ? t.order.paidOnline : t.order.paid}
          </p>
        )}
      </Row>

      {stepError ? (
        <div role="alert" className="flex flex-col gap-3 rounded-xl bg-danger-soft px-4 py-3 text-[15px] font-medium text-danger">
          {stepError.message}
          {stepError.callShop ? (
            <LinkButton variant="danger" href={telHref(supportPhone)}>
              <Phone aria-hidden className="size-5" />
              {t.common.callShop} · {supportPhone}
            </LinkButton>
          ) : null}
        </div>
      ) : null}

      {!step ? <p className="px-1 text-[15px] text-muted">{t.order.noNextStep}</p> : null}

      {locked ? (
        <div role="alert" className="flex flex-col gap-3 rounded-xl bg-danger-soft px-4 py-3 text-[15px] font-medium text-danger">
          {t.deliver.locked}
          <LinkButton variant="danger" href={telHref(supportPhone)}>
            <Phone aria-hidden className="size-5" />
            {t.common.callShop} · {supportPhone}
          </LinkButton>
        </div>
      ) : step ? (
        <div
          className="fixed inset-x-0 z-20 border-t border-border bg-surface/95 px-4 py-3 backdrop-blur"
          // Sits on top of the bottom nav (4rem plus the phone's safe area).
          style={{ bottom: "calc(4rem + env(safe-area-inset-bottom))" }}
        >
          <div className="mx-auto flex max-w-md flex-col gap-2">
            {block ? (
              <p id="step-blocked" className="text-center text-[15px] font-medium text-warning">
                {blockReason[block]}
              </p>
            ) : null}
            <Button
              size="lg"
              busy={sending}
              // Looks disabled with the reason above, but still answers a press: the API then says why it refused.
              aria-disabled={block ? true : undefined}
              aria-describedby={block ? "step-blocked" : undefined}
              className={block ? "opacity-60" : undefined}
              onClick={() => (step === "delivered" ? setDelivering(true) : setConfirming(true))}
            >
              {t.steps[step]}
            </Button>
          </div>
        </div>
      ) : null}

      {step && step !== "delivered" ? (
        <Sheet open={confirming} title={t.steps[step]} description={t.steps.confirm[step](order.orderNumber)} onClose={() => !sending && setConfirming(false)}>
          <Button size="lg" busy={sending} onClick={() => void runStep()}>
            {t.steps.confirmYes}
          </Button>
          <Button variant="ghost" disabled={sending} onClick={() => setConfirming(false)}>
            {t.common.cancel}
          </Button>
        </Sheet>
      ) : null}

      {step === "delivered" ? (
        <DeliverSheet
          open={delivering}
          orderId={order.id}
          orderNumber={order.orderNumber}
          amountDuePaise={order.amountDuePaise}
          supportPhone={supportPhone}
          submit={deliver}
          onClose={() => setDelivering(false)}
        />
      ) : null}
    </div>
  );
}

function OrderFromQuery() {
  const { t } = useI18n();
  const id = useSearchParams().get("id");
  if (!id) return <Banner tone="danger">{t.order.missingId}</Banner>;
  return <OrderView key={id} id={id} />;
}

/** /order?id=… : a query parameter, not a route segment, so the site stays a plain static export. */
export default function OrderPage() {
  return (
    <Suspense>
      <OrderFromQuery />
    </Suspense>
  );
}
