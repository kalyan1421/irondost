import type { DriverOrder, OrderAddress } from "./api/types";

/** Test-only builders. Not imported by the app. */

export const ME = "driver-me";
export const OTHER = "driver-other";

export function address(over: Partial<OrderAddress> = {}): OrderAddress {
  return {
    label: "Home",
    formatted: "Flat 302, Sai Residency, Road 12, Banjara Hills, Hyderabad 500034",
    houseNo: "Flat 302",
    building: "Sai Residency",
    street: "Road 12",
    area: "Banjara Hills",
    landmark: "Opp. Park",
    city: "Hyderabad",
    state: "Telangana",
    pincode: "500034",
    latitude: 17.4126,
    longitude: 78.4482,
    contactName: "Priya",
    contactPhone: "+919876543210",
    ...over,
  };
}

export function order(over: Partial<DriverOrder> = {}): DriverOrder {
  return {
    id: "o1",
    orderNumber: "ID001042",
    status: "PICKUP_ASSIGNED",
    deliveryCode: null,
    deliveryCodeLocked: false,
    source: "CUSTOMER_APP",
    pickupDate: "2026-11-30",
    pickupSlot: "MORNING",
    pickupSlotLabel: "07:00–11:00",
    deliveryDate: "2026-12-02",
    deliverySlot: "EVENING",
    deliverySlotLabel: "17:00–21:00",
    pickupAddress: address(),
    deliveryAddress: address(),
    instructions: null,
    careNote: null,
    carePhotoUrls: [],
    items: [],
    subtotalPaise: 0,
    discountPaise: 0,
    deliveryFeePaise: 0,
    isExpress: false,
    expressFeePaise: 0,
    totalPaise: 0,
    paidPaise: 0,
    refundedPaise: 0,
    travelChargeKept: false,
    amountDuePaise: 0,
    dueState: "NONE",
    promoCode: null,
    paymentMethod: "COD",
    paymentStatus: "UNPAID",
    customer: { id: "c1", name: "Priya", phone: "+919876543210" },
    pickupDriver: { id: ME, name: "Ravi", phone: null },
    deliveryDriver: null,
    allowedNextStatuses: [],
    dispatchFailedAt: null,
    cancelReason: null,
    pickedUpAt: null,
    deliveredAt: null,
    cancelledAt: null,
    rescheduleCount: 0,
    reschedulesRemaining: 2,
    canReschedule: false,
    createdAt: "2026-11-29T10:00:00.000Z",
    updatedAt: "2026-11-29T10:00:00.000Z",
    referralCode: null,
    turnaroundHours: null,
    rating: null,
    canRate: false,
    intake: null,
    ...over,
  };
}
