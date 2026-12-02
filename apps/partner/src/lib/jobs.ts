import type { DispatchLeg, DriverOrder, ItemUnit, OrderAdjustment, OrderAddress, OrderStatus, TimeSlot } from "./api/types";

/** The one thing the partner does next on an order, as the big button on the order screen. */
export type NextStep = "picked-up" | "at-workshop" | "out-for-delivery" | "delivered";

const PICKUP_STATUSES: readonly OrderStatus[] = ["PICKUP_ASSIGNED", "PICKED_UP"];
const DELIVERY_STATUSES: readonly OrderStatus[] = ["DELIVERY_ASSIGNED", "OUT_FOR_DELIVERY"];

/** Which leg an order is on for the partner right now: pickup until it reaches the workshop, then delivery. */
export function legOf(status: OrderStatus): DispatchLeg | null {
  if (PICKUP_STATUSES.includes(status)) return "PICKUP";
  if (DELIVERY_STATUSES.includes(status)) return "DELIVERY";
  return null;
}

type StepOrder = Pick<DriverOrder, "status" | "pickupDriver" | "deliveryDriver">;

/**
 * The next step for this partner, or null when there is nothing for them to do (the order moved on, or the leg
 * belongs to someone else). At the door the pickup partner photographs the clothes (at least one photo) and can change
 * the items; a higher total waits for the customer's OK in the customer app before "Picked up" (owner, 2 Dec 2026).
 */
export function nextStep(order: StepOrder, partnerId: string | null | undefined): NextStep | null {
  const mine = (p: { id: string } | null) => !partnerId || p?.id === partnerId;
  switch (order.status) {
    case "PICKUP_ASSIGNED":
      return mine(order.pickupDriver) ? "picked-up" : null;
    case "PICKED_UP":
      return mine(order.pickupDriver) ? "at-workshop" : null;
    case "DELIVERY_ASSIGNED":
      return mine(order.deliveryDriver) ? "out-for-delivery" : null;
    case "OUT_FOR_DELIVERY":
      return mine(order.deliveryDriver) ? "delivered" : null;
    default:
      return null;
  }
}

/** The price request the customer still has to decide, if any. */
export function pendingRequest(order: Pick<DriverOrder, "adjustments">): OrderAdjustment | null {
  return order.adjustments?.find((a) => a.status === "PENDING_CUSTOMER") ?? null;
}

/** Why "Picked up" is not ready yet: no photo saved, the customer's OK on a higher total, or unsaved item changes. */
export type PickupBlock = "photo" | "approval" | "draft";

export function pickupBlock(order: Pick<DriverOrder, "intake" | "adjustments">, itemsDirty: boolean): PickupBlock | null {
  if (!order.intake?.photoUrls.length) return "photo";
  if (pendingRequest(order)) return "approval";
  if (itemsDirty) return "draft";
  return null;
}

const SLOT_RANK: Record<TimeSlot, number> = { MORNING: 0, NOON: 1, EVENING: 2 };

/** The leg to show: the current one, else the delivery once delivered, else the pickup (workshop, cancelled). */
export function shownLeg(status: OrderStatus): DispatchLeg {
  return legOf(status) ?? (status === "DELIVERED" ? "DELIVERY" : "PICKUP");
}

/** The window that matters for the order's current leg. */
export function legWindow(order: DriverOrder): { date: string; slot: TimeSlot; slotLabel: string } {
  return shownLeg(order.status) === "DELIVERY"
    ? { date: order.deliveryDate, slot: order.deliverySlot, slotLabel: order.deliverySlotLabel }
    : { date: order.pickupDate, slot: order.pickupSlot, slotLabel: order.pickupSlotLabel };
}

/** The address the partner is going to for the current leg. */
export function legAddress(order: DriverOrder): OrderAddress {
  return shownLeg(order.status) === "DELIVERY" ? order.deliveryAddress : order.pickupAddress;
}

function byWindow(a: DriverOrder, b: DriverOrder): number {
  const wa = legWindow(a);
  const wb = legWindow(b);
  if (wa.date !== wb.date) return wa.date < wb.date ? -1 : 1;
  if (wa.slot !== wb.slot) return SLOT_RANK[wa.slot] - SLOT_RANK[wb.slot];
  return a.orderNumber.localeCompare(b.orderNumber);
}

/** Splits active tasks into the two lists on Today, each in time order (earliest window first). */
export function splitSections(tasks: readonly DriverOrder[]): { pickups: DriverOrder[]; deliveries: DriverOrder[] } {
  const pickups = tasks.filter((t) => legOf(t.status) === "PICKUP").sort(byWindow);
  const deliveries = tasks.filter((t) => legOf(t.status) === "DELIVERY").sort(byWindow);
  return { pickups, deliveries };
}

/** "Banjara Hills, Hyderabad": the locality, never the house number. */
export function areaLine(address: Pick<OrderAddress, "area" | "city">): string {
  return [address.area, address.city].filter(Boolean).join(", ");
}

/** Google Maps directions to the address: exact pin when there is one, else the address text. */
export function directionsUrl(
  address: Pick<OrderAddress, "latitude" | "longitude" | "formatted">,
): string {
  const destination =
    address.latitude != null && address.longitude != null
      ? `${address.latitude},${address.longitude}`
      : address.formatted;
  return `https://www.google.com/maps/dir/?api=1&destination=${encodeURIComponent(destination)}`;
}

/** Quantities per unit as booked ("3 pieces · 2 kg"). Kilograms are never added to pieces. */
export function quantitiesByUnit(
  items: ReadonlyArray<{ unit: ItemUnit; quantity: number }>,
): Array<{ unit: ItemUnit; quantity: number }> {
  const totals = new Map<ItemUnit, number>();
  for (const i of items) totals.set(i.unit, (totals.get(i.unit) ?? 0) + i.quantity);
  return [...totals].map(([unit, quantity]) => ({ unit, quantity }));
}
