import type { Dictionary } from "@/i18n/en";
import { ApiError } from "./api/client";
import { rupees } from "./format";

/** What the screen shows for a failed call, in the partner's language. */
export interface ErrorView {
  code: string;
  message: string;
  /** DELIVERY_CODE_WRONG: tries left before the code locks. */
  attemptsLeft?: number;
  /** The shop has to finish this one: show the shop's number next to the message. */
  callShop?: boolean;
}

const SIMPLE_CODES = [
  "NETWORK",
  "TIMEOUT",
  "NOT_REGISTERED",
  "WRONG_APP",
  "ACCOUNT_DISABLED",
  "OFFER_CLOSED",
  "OFFER_EXPIRED",
  "OFFER_TAKEN",
  "TOO_MANY_ACTIVE",
  "INVALID_TRANSITION",
  "ORDER_CHANGED",
  "ORDER_CANCELLED",
  "NOT_YOUR_ORDER",
  "NOT_FOUND",
  "APPROVAL_PENDING",
  "PICKUP_PHOTOS_REQUIRED",
  "PHOTOS_LOCKED",
  "ITEMS_LOCKED",
  "DELIVERY_PHOTO_REQUIRED",
  "INVALID_PHOTO",
  "NOTHING_TO_HAND_OVER",
  "CASH_CHANGED",
  "UPI_ALREADY_PENDING",
  "OVERPAYMENT",
  "NOTHING_DUE",
  "DUES_WAIVED",
  "UPI_PENDING",
  "UPI_NOT_ALLOWED",
] as const;

type SimpleCode = (typeof SIMPLE_CODES)[number];
const isSimple = (code: string): code is SimpleCode => (SIMPLE_CODES as readonly string[]).includes(code);

/** Maps an API error code to plain words. Unknown codes fall back to the API's own message, which is plain English. */
export function describeError(err: unknown, t: Dictionary): ErrorView {
  if (!(err instanceof ApiError)) {
    return { code: "UNKNOWN", message: t.errors.generic };
  }
  const { code, status, details } = err;

  if (code === "DELIVERY_CODE_WRONG") {
    const left = Number(details?.attemptsLeft);
    const attemptsLeft = Number.isFinite(left) ? Math.max(0, left) : undefined;
    // The fifth wrong code: the API counts it as wrong, but the code is now locked. Say so, with the shop's number,
    // rather than "0 tries left" and an open box whose next code would only come back 423.
    if (attemptsLeft === 0) {
      return { code: "DELIVERY_CODE_LOCKED", attemptsLeft, message: t.errors.DELIVERY_CODE_LOCKED, callShop: true };
    }
    return {
      code,
      attemptsLeft,
      message: attemptsLeft === undefined ? t.deliver.wrongCodePlain : t.deliver.wrongCode(attemptsLeft),
    };
  }
  if (code === "DELIVERY_CODE_LOCKED" || status === 423) {
    return { code: "DELIVERY_CODE_LOCKED", message: t.errors.DELIVERY_CODE_LOCKED, callShop: true };
  }
  if (code === "PAYMENT_DUE") {
    const due = Number(details?.amountDuePaise);
    return { code, message: t.errors.PAYMENT_DUE(Number.isFinite(due) ? rupees(due) : "") };
  }
  if (code === "ACCOUNT_DISABLED") return { code, message: t.errors.ACCOUNT_DISABLED, callShop: true };
  if (isSimple(code)) return { code, message: t.errors[code] };
  if (status === 401) return { code: "UNAUTHORIZED", message: t.errors.UNAUTHORIZED };
  if (status === 429) return { code: "RATE_LIMITED", message: t.errors.RATE_LIMITED };
  if (status >= 500) return { code, message: t.errors.SERVER };
  return { code, message: err.message || t.errors.generic };
}
