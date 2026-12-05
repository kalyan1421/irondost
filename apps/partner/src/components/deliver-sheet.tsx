"use client";

import { Camera, Loader2, Phone, RotateCw, X } from "lucide-react";
import { useRef, useState } from "react";
import { useI18n } from "@/i18n/i18n-provider";
import { partnerApi } from "@/lib/api/partner-api";
import type { DeliverRequest, PhotoUpload, ShopUpiPayment, ShopUpiRequest } from "@/lib/api/types";
import { describeError, type ErrorView } from "@/lib/errors";
import { rupees, telHref } from "@/lib/format";
import { shrinkPhoto } from "./pickup-step";
import { PaymentLinkSlot } from "./payment-link-slot";
import { Banner, Button, cx, LinkButton, Sheet } from "./ui";

/** The most handover photos one delivery keeps (the API's limit too). */
export const MAX_DELIVERY_PHOTOS = 3;

interface Shot {
  id: string;
  file: Blob;
  preview: string | null;
  status: "uploading" | "done" | "failed";
  key?: string;
}

function previewOf(file: Blob): string | null {
  try {
    return typeof URL.createObjectURL === "function" ? URL.createObjectURL(file) : null;
  } catch {
    return null;
  }
}
const forget = (shot: Shot) => {
  if (shot.preview && typeof URL.revokeObjectURL === "function") URL.revokeObjectURL(shot.preview);
};

/** The API refused the photos (missing, or not this partner's fresh upload): take them again. */
const PHOTO_ERRORS = ["DELIVERY_PHOTO_REQUIRED", "INVALID_PHOTO"];

/** The API's rule for a UPI reference: 4 to 40 of A-Z a-z 0-9 - _. */
const UPI_REFERENCE = /^[A-Za-z0-9_-]{4,40}$/;

/**
 * Delivered: a photo of the handover (1 to 3, uploaded as soon as each is taken), the customer's 4-digit code, then
 * the "Collect payment" step when money is due (cash received, or the backup: paid by UPI to the shop QR), then submit. Next stays off until a photo has uploaded.
 * A shop-QR payment is only recorded as pending; the shop confirms it, and Delivered goes through with collectedCash false.
 * A wrong code comes back as 422 DELIVERY_CODE_WRONG with the tries left; five wrong codes lock it (423).
 */
export function DeliverSheet({
  open,
  orderId,
  orderNumber,
  amountDuePaise,
  supportPhone,
  submit,
  onClose,
  uploadPhoto = (file) => partnerApi.uploadDeliveryPhoto(file),
  recordShopUpi = (id, body) => partnerApi.recordShopUpi(id, body),
}: {
  open: boolean;
  orderId: string;
  orderNumber: string;
  amountDuePaise: number;
  supportPhone: string;
  submit: (body: DeliverRequest) => Promise<unknown>;
  onClose: () => void;
  uploadPhoto?: (file: Blob) => Promise<PhotoUpload>;
  recordShopUpi?: (orderId: string, body: ShopUpiRequest) => Promise<ShopUpiPayment>;
}) {
  const { t } = useI18n();
  const [step, setStep] = useState<"photo" | "code" | "cash" | "upi" | "upiWaiting">("photo");
  const [code, setCode] = useState("");
  const [shots, setShots] = useState<Shot[]>([]);
  const [sending, setSending] = useState(false);
  const [error, setError] = useState<ErrorView | null>(null);
  const [reference, setReference] = useState("");
  const [recordedPaise, setRecordedPaise] = useState<number | null>(null);
  const [photoNote, setPhotoNote] = useState<string | null>(null);
  const nextId = useRef(0);
  const locked = error?.code === "DELIVERY_CODE_LOCKED";
  const due = amountDuePaise > 0;
  const photoKeys = shots.flatMap((s) => (s.status === "done" && s.key ? [s.key] : []));
  const photosReady = photoKeys.length > 0 && shots.every((s) => s.status !== "uploading");
  const room = MAX_DELIVERY_PHOTOS - shots.length;

  function clearPhotos() {
    shots.forEach(forget);
    setShots([]);
  }

  /** Closing keeps the photos taken, so opening again goes straight on; the code is typed again. */
  function close() {
    if (sending) return;
    setStep("photo");
    setCode("");
    setError(null);
    setPhotoNote(null);
    onClose();
  }

  function upload(shot: Shot) {
    void (async () => {
      try {
        const up = await uploadPhoto(await shrinkPhoto(shot.file));
        setShots((ss) => ss.map((x) => (x.id === shot.id ? { ...x, status: "done", key: up.key } : x)));
      } catch {
        setShots((ss) => ss.map((x) => (x.id === shot.id ? { ...x, status: "failed" } : x)));
      }
    })();
  }

  function onFiles(files: FileList | null) {
    setPhotoNote(null);
    setError(null);
    const chosen = Array.from(files ?? []);
    if (chosen.length > room) setPhotoNote(t.deliver.photosMax);
    const added = chosen.slice(0, Math.max(0, room)).map<Shot>((file) => ({
      id: `d${nextId.current++}`,
      file,
      preview: previewOf(file),
      status: "uploading",
    }));
    setShots((ss) => [...ss, ...added]);
    added.forEach(upload);
  }

  function retry(shot: Shot) {
    const again = { ...shot, status: "uploading" as const };
    setShots((ss) => ss.map((x) => (x.id === shot.id ? again : x)));
    upload(again);
  }

  function remove(shot: Shot) {
    forget(shot);
    setShots((ss) => ss.filter((x) => x.id !== shot.id));
  }

  async function send(collectedCash?: boolean) {
    setSending(true);
    setError(null);
    try {
      await submit({ code, photoKeys, ...(collectedCash === undefined ? {} : { collectedCash }) });
      setStep("photo");
      setCode("");
      clearPhotos();
      setReference("");
      setRecordedPaise(null);
      onClose();
    } catch (err) {
      const view = describeError(err, t);
      setError(view);
      if (view.code === "DELIVERY_CODE_WRONG") {
        setStep("code");
        setCode("");
      } else if (PHOTO_ERRORS.includes(view.code)) {
        clearPhotos();
        setStep("photo");
      }
    } finally {
      setSending(false);
    }
  }

  /** The customer paid the shop QR: record it as pending, then Delivered unlocks without cash. */
  async function recordUpi() {
    const ref = reference.trim();
    if (ref && !UPI_REFERENCE.test(ref)) {
      setError({ code: "BAD_REFERENCE", message: t.deliver.upiReferenceBad });
      return;
    }
    setSending(true);
    setError(null);
    try {
      await recordShopUpi(orderId, { amountPaise: amountDuePaise, ...(ref ? { reference: ref } : {}) });
      setRecordedPaise(amountDuePaise);
      setStep("upiWaiting");
    } catch (err) {
      const view = describeError(err, t);
      setError(view);
      // One is already waiting for the shop (an earlier try): carry on to the waiting view, with the reason shown.
      if (view.code === "UPI_ALREADY_PENDING") setRecordedPaise(amountDuePaise);
    } finally {
      setSending(false);
    }
  }

  function onCodeSubmit(e: React.FormEvent) {
    e.preventDefault();
    if (code.length !== 4 || sending) return;
    if (due) {
      setError(null);
      setStep(recordedPaise === null ? "cash" : "upiWaiting");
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

  if (step === "photo" && !locked) {
    return (
      <Sheet open={open} title={t.deliver.photoTitle} description={t.deliver.photoHelp} onClose={close}>
        {shots.length ? (
          <ul className="grid grid-cols-3 gap-2">
            {shots.map((shot, i) => (
              <li key={shot.id} className="relative aspect-square overflow-hidden rounded-xl bg-surface-soft">
                {shot.preview ? (
                  // eslint-disable-next-line @next/next/no-img-element -- a local preview of the photo just taken.
                  <img src={shot.preview} alt={t.deliver.photo(i + 1)} className={cx("size-full object-cover", shot.status !== "done" && "opacity-60")} />
                ) : null}
                {shot.status === "uploading" ? (
                  <div role="status" className="absolute inset-0 flex items-center justify-center text-primary">
                    <Loader2 aria-hidden className="size-7 animate-spin" />
                    <span className="sr-only">{t.deliver.uploading}</span>
                  </div>
                ) : shot.status === "failed" ? (
                  <div className="absolute inset-0 flex flex-col items-center justify-center gap-1 bg-danger-soft/90 p-1 text-center">
                    <p role="alert" className="text-[13px] font-semibold leading-tight text-danger">
                      {t.deliver.uploadFailed}
                    </p>
                    <button
                      type="button"
                      aria-label={t.deliver.retryPhoto(i + 1)}
                      onClick={() => retry(shot)}
                      className="flex size-9 items-center justify-center rounded-full bg-surface text-danger"
                    >
                      <RotateCw aria-hidden className="size-5" />
                    </button>
                  </div>
                ) : null}
                {shot.status !== "uploading" ? (
                  <button
                    type="button"
                    aria-label={t.deliver.removePhoto(i + 1)}
                    onClick={() => remove(shot)}
                    className="absolute right-1 top-1 flex size-9 items-center justify-center rounded-full bg-scrim text-white"
                  >
                    <X aria-hidden className="size-5" />
                  </button>
                ) : null}
              </li>
            ))}
          </ul>
        ) : null}
        {errorBlock}
        {photoNote ? <p className="text-[15px] font-medium text-danger">{photoNote}</p> : null}
        <label
          className={cx(
            "inline-flex min-h-12 w-full select-none items-center justify-center gap-2 rounded-xl border-2 px-4 text-base font-semibold",
            room > 0 ? "cursor-pointer border-primary bg-surface text-primary active:bg-primary-soft" : "border-border text-muted",
          )}
        >
          <Camera aria-hidden className="size-5" />
          {t.deliver.takePhoto}
          <input
            type="file"
            accept="image/*"
            capture="environment"
            multiple
            disabled={room <= 0}
            className="sr-only"
            onChange={(e) => {
              onFiles(e.target.files);
              e.target.value = "";
            }}
          />
        </label>
        <Button
          size="lg"
          disabled={!photosReady}
          onClick={() => {
            setError(null);
            setStep("code");
          }}
        >
          {t.deliver.next}
        </Button>
        {!photosReady ? <p className="text-center text-[13px] text-muted">{t.deliver.needPhoto}</p> : null}
        <Button variant="ghost" onClick={close}>
          {t.common.cancel}
        </Button>
      </Sheet>
    );
  }

  if (step === "cash" && !locked) {
    return (
      <Sheet open={open} title={t.deliver.collectTitle} description={orderNumber} onClose={close}>
        <DueAmount paise={amountDuePaise} />
        {errorBlock}
        <Button variant="success" size="lg" busy={sending} onClick={() => void send(true)}>
          {t.deliver.cashYes(rupees(amountDuePaise))}
        </Button>
        <PaymentLinkSlot orderId={orderId} amountDuePaise={amountDuePaise} />
        <Button variant="secondary" disabled={sending} onClick={() => void send(false)}>
          {t.deliver.cashNo}
        </Button>
        <div className="mt-1 flex flex-col gap-2 border-t border-border pt-3">
          <p className="text-[13px] font-semibold uppercase tracking-wide text-muted">{t.deliver.upiBackupLabel}</p>
          <Button
            variant="secondary"
            disabled={sending}
            onClick={() => {
              setError(null);
              setStep("upi");
            }}
          >
            {t.deliver.upiOption}
          </Button>
        </div>
        <Button variant="ghost" disabled={sending} onClick={() => setStep("code")}>
          {t.common.back}
        </Button>
      </Sheet>
    );
  }

  if (step === "upi" && !locked) {
    return (
      <Sheet open={open} title={t.deliver.upiTitle} description={t.deliver.upiHelp} onClose={close}>
        <DueAmount paise={amountDuePaise} label={t.deliver.upiAmount(rupees(amountDuePaise))} />
        <label htmlFor="upi-reference" className="text-[13px] font-semibold text-muted">
          {t.deliver.upiReference}
        </label>
        <input
          id="upi-reference"
          type="text"
          autoComplete="off"
          autoCapitalize="characters"
          maxLength={40}
          disabled={sending}
          value={reference}
          onChange={(e) => setReference(e.target.value)}
          aria-describedby="upi-reference-help"
          className="h-14 w-full rounded-xl border-2 border-border-strong bg-surface px-4 font-mono text-lg focus:border-primary disabled:bg-surface-soft"
        />
        <p id="upi-reference-help" className="-mt-1 text-[13px] text-muted">
          {t.deliver.upiReferenceHelp}
        </p>
        {errorBlock}
        {error?.code === "UPI_ALREADY_PENDING" ? (
          <Button size="lg" onClick={() => setStep("upiWaiting")}>
            {t.deliver.upiWaitingTitle}
          </Button>
        ) : (
          <Button size="lg" busy={sending} onClick={() => void recordUpi()}>
            {t.deliver.upiRecord}
          </Button>
        )}
        <Button variant="ghost" disabled={sending} onClick={() => setStep("cash")}>
          {t.common.back}
        </Button>
      </Sheet>
    );
  }

  if (step === "upiWaiting" && !locked) {
    return (
      <Sheet open={open} title={t.deliver.upiWaitingTitle} description={orderNumber} onClose={close}>
        <Banner tone="warning">{t.deliver.upiWaitingBody(rupees(recordedPaise ?? amountDuePaise))}</Banner>
        {errorBlock}
        <Button variant="success" size="lg" busy={sending} onClick={() => void send(false)}>
          {t.deliver.markDelivered}
        </Button>
        <Button variant="ghost" disabled={sending} onClick={() => setStep("cash")}>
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
        {!locked ? (
          <Button variant="ghost" disabled={sending} onClick={() => setStep("photo")}>
            {t.common.back}
          </Button>
        ) : null}
        <Button variant="ghost" disabled={sending} onClick={close}>
          {locked ? t.common.close : t.common.cancel}
        </Button>
      </form>
    </Sheet>
  );
}

/** The amount still due, large, so it can be read at arm's length at the door. */
function DueAmount({ paise, label }: { paise: number; label?: string }) {
  const { t } = useI18n();
  return (
    <div className="flex flex-col items-center gap-1 rounded-2xl bg-offer-soft px-4 py-4 text-on-offer">
      <span className="text-[13px] font-semibold uppercase tracking-wide">{label ?? t.deliver.collectDue}</span>
      <span className="font-heading text-4xl font-bold tabular" data-testid="amount-due">
        {rupees(paise)}
      </span>
    </div>
  );
}
