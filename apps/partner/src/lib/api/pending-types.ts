/**
 * Hand-written types for API additions that are being built alongside this app and are not in
 * packages/contracts/openapi.json yet. When the API ships them and `pnpm gen:api` regenerates schema.d.ts:
 *
 * - DriverOrder: drop PendingDriverOrderFields from types.ts (OrderDto will carry deliveryCodeLocked).
 * - DeliverRequest: use components["schemas"]["DeliverDto"] (it gains `code`).
 * - DriverSummary / DriverSummaryJob: use the generated summary DTOs.
 *
 * Nothing else in the app needs to change: every import goes through types.ts.
 */

/** Fields the driver view of OrderDto gains (amountDuePaise and isExpress already exist in the contract). */
export interface PendingDriverOrderFields {
  /** Five wrong delivery codes: the partner can no longer mark it delivered; the shop finishes it in admin. */
  deliveryCodeLocked?: boolean;
}

/** POST /v1/driver/orders/:id/delivered */
export interface DeliverRequest {
  /** The customer's 4-digit delivery code. */
  code: string;
  /** True when cash for the amount due was collected. */
  collectedCash?: boolean;
  note?: string;
}

export interface DriverSummaryJob {
  orderId: string;
  orderNumber: string;
  leg: "PICKUP" | "DELIVERY";
  /** ISO timestamp. */
  doneAt: string;
  cashCollectedPaise: number;
}

/** GET /v1/driver/summary?date=YYYY-MM-DD (IST business date). */
export interface DriverSummary {
  date: string;
  pickupsDone: number;
  deliveriesDone: number;
  cashCollectedPaise: number;
  jobs: DriverSummaryJob[];
}

/** `details` of a 422 DELIVERY_CODE_WRONG. */
export interface DeliveryCodeWrongDetails {
  attemptsLeft: number;
}
