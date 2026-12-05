import type { AdminDue, BusinessSettings, CatalogCategory, CatalogItem, Driver, Order, OrderAddress, Payment } from "@/lib/api/types";

const address: OrderAddress = {
  label: "Home",
  formatted: "12, Road 3, Jubilee Hills, Hyderabad",
  houseNo: "12",
  building: null,
  street: "Road 3",
  area: "Jubilee Hills",
  landmark: null,
  city: "Hyderabad",
  state: "Telangana",
  pincode: "500033",
  latitude: null,
  longitude: null,
  contactName: "Asha",
  contactPhone: "+919876543210",
};

export function makeOrder(overrides: Partial<Order> = {}): Order {
  return {
    id: "ord_1",
    orderNumber: "ID-1001",
    revision: 3,
    adjustments: [],
    status: "PENDING",
    source: "CUSTOMER_APP",
    pickupDate: "2026-12-01",
    pickupSlot: "MORNING",
    pickupSlotLabel: "10:00–13:00",
    deliveryDate: "2026-12-03",
    deliverySlot: "MORNING",
    deliverySlotLabel: "10:00–13:00",
    pickupAddress: address,
    deliveryAddress: address,
    instructions: null,
    careNote: null,
    carePhotoUrls: [],
    items: [
      { id: "line_1", catalogItemId: "item_shirt", name: "Shirt", unit: "PIECE", unitPricePaise: 1500, quantity: 4, lineTotalPaise: 6000 },
    ],
    subtotalPaise: 6000,
    discountPaise: 0,
    deliveryFeePaise: 0,
    isExpress: false,
    expressFeePaise: 0,
    totalPaise: 6000,
    paidPaise: 0,
    refundedPaise: 0,
    refundablePaise: 0,
    travelChargeKept: false,
    amountDuePaise: 6000,
    promoCode: null,
    paymentMethod: "COD",
    paymentStatus: "UNPAID",
    customer: { id: "cus_1", name: "Asha", phone: "+919876543210" },
    pickupDriver: null,
    deliveryDriver: null,
    allowedNextStatuses: [],
    dispatchFailedAt: null,
    cancelReason: null,
    pickedUpAt: null,
    deliveredAt: null,
    cancelledAt: null,
    rescheduleCount: 0,
    reschedulesRemaining: 2,
    canReschedule: true,
    createdAt: "2026-11-30T10:00:00.000Z",
    updatedAt: "2026-11-30T10:00:00.000Z",
    refunds: [],
    referralCode: null,
    turnaroundHours: 48,
    rating: null,
    canRate: false,
    intake: null,
    deliveryCode: null,
    dueState: "NONE",
    ...overrides,
  };
}

export function makePayment(overrides: Partial<Payment> = {}): Payment {
  return {
    id: "pay_1",
    provider: "RAZORPAY",
    status: "CAPTURED",
    amountPaise: 6000,
    razorpayPaymentId: "pay_rzp_1",
    createdAt: "2026-11-30T10:05:00.000Z",
    ...overrides,
  };
}

export function makeDriver(overrides: Partial<Driver> = {}): Driver {
  return {
    id: "drv_1",
    phone: "+919000000001",
    name: "Ravi",
    isActive: true,
    isOnline: true,
    vehicleNumber: null,
    licenseNumber: null,
    latitude: null,
    longitude: null,
    locationUpdatedAt: null,
    lastLoginAt: null,
    activeLegs: 0,
    cashHeldPaise: 0,
    overCap: false,
    ...overrides,
  };
}

export function makeSettings(overrides: Partial<BusinessSettings> = {}): BusinessSettings {
  return {
    adjustmentExpiryHours: 12,
    issueFirstResponseHours: null,
    minOrderPaise: 20000,
    deliveryFeePaise: 4000,
    freeDeliveryAbovePaise: 50000,
    minTurnaroundHours: 48,
    bookingCutoffMinutes: 30,
    maxAdvanceDays: 7,
    dispatchLeadMinutes: 60,
    dispatchBatchSize: 3,
    offerTimeoutSeconds: 60,
    dispatchRetryMinutes: 5,
    driverMaxActiveLegs: 4,
    driverLocationMaxAgeMinutes: 15,
    supportPhone: "+917993434932",
    supportEmail: "irondost5@gmail.com",
    serviceCenterLatitude: null,
    serviceCenterLongitude: null,
    serviceRadiusKm: null,
    servicePincodes: [],
    pickupCapacityPerSlot: null,
    expressEnabled: false,
    expressTurnaroundHours: 24,
    expressSurchargePercent: 50,
    expressMinFeePaise: 3000,
    dispatchMode: "OFFERS",
    singlePartnerId: null,
    orderEmailEnabled: false,
    orderEmailRecipients: [],
    orderEmailSubject: "New order {orderNumber} · {total}",
    orderEmailConfigured: true,
    cashSoftCapPaise: 500000,
    updatedAt: "2026-11-30T10:00:00.000Z",
    ...overrides,
  };
}

export function makeItem(overrides: Partial<CatalogItem> = {}): CatalogItem {
  return {
    id: "item_shirt",
    categoryId: "cat_iron",
    name: "Shirt",
    description: null,
    unit: "PIECE",
    pricePaise: 1500,
    offerPricePaise: null,
    effectivePricePaise: 1500,
    imageUrl: null,
    sortOrder: 0,
    isActive: true,
    ...overrides,
  };
}

export function makeCategory(overrides: Partial<CatalogCategory> = {}): CatalogCategory {
  return {
    id: "cat_iron",
    name: "Ironing",
    slug: "ironing",
    imageUrl: null,
    sortOrder: 0,
    isActive: true,
    turnaroundHours: 48,
    customTurnaroundHours: null,
    expressAllowed: true,
    items: [makeItem()],
    ...overrides,
  };
}

export function makeDue(overrides: Partial<AdminDue> = {}): AdminDue {
  return {
    orderId: "ord_1",
    orderNumber: "ID001042",
    customer: { id: "cus_1", name: "Asha", phone: "+919000000001" },
    duePaise: 24_800,
    deliveredAt: "2026-12-03T10:00:00.000Z",
    daysOverdue: 3,
    remindedAt24: "2026-12-04T10:00:00.000Z",
    remindedAt72: null,
    waived: false,
    pendingUpi: false,
    pendingUpiPaymentId: null,
    ...overrides,
  };
}
