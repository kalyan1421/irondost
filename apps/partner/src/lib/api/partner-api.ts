import { request } from "./client";
import type {
  CatalogCategory,
  CashHandover,
  CashHandoverMethod,
  DeliverRequest,
  DriverCash,
  DriverOrder,
  DriverRoute,
  DriverSummary,
  ItemsQuote,
  ItemsRequest,
  Me,
  Offer,
  ShopUpiPayment,
  ShopUpiRequest,
  PhotoUpload,
  PickupPhotosRequest,
  PublicConfig,
  User,
} from "./types";

/** Every API call the partner app makes. Paths are relative to /v1. */
export const partnerApi = {
  startSession: () => request<User>("POST", "/auth/session", { body: { app: "PARTNER" } }),
  me: () => request<Me>("GET", "/me"),
  config: () => request<PublicConfig>("GET", "/config"),

  setOnline: (isOnline: boolean) => request<void>("PUT", "/driver/online", { body: { isOnline } }),
  sendLocation: (latitude: number, longitude: number) =>
    request<void>("PUT", "/driver/location", { body: { latitude, longitude } }),

  offers: () => request<Offer[]>("GET", "/driver/offers"),
  acceptOffer: (offerId: string) => request<DriverOrder>("POST", `/driver/offers/${offerId}/accept`),
  rejectOffer: (offerId: string) => request<void>("POST", `/driver/offers/${offerId}/reject`),

  tasks: (scope: "active" | "history") => request<DriverOrder[]>("GET", "/driver/tasks", { query: { scope } }),
  order: (id: string) => request<DriverOrder>("GET", `/driver/orders/${id}`),

  /** One photo of the clothes at the door; attach the returned key with savePickupPhotos. */
  uploadPickupPhoto: (file: Blob, filename = "photo.jpg") => {
    const body = new FormData();
    body.append("file", file, filename);
    return request<PhotoUpload>("POST", "/driver/uploads/pickup-photos", { body });
  },
  savePickupPhotos: (id: string, body: PickupPhotosRequest) =>
    request<DriverOrder>("PUT", `/driver/orders/${id}/pickup-photos`, { body }),
  quoteItems: (id: string, body: ItemsRequest) => request<ItemsQuote>("POST", `/driver/orders/${id}/items/quote`, { body }),
  updateItems: (id: string, body: ItemsRequest) => request<DriverOrder>("PUT", `/driver/orders/${id}/items`, { body }),
  catalog: () => request<CatalogCategory[]>("GET", "/catalog"),

  pickedUp: (id: string) => request<DriverOrder>("POST", `/driver/orders/${id}/picked-up`),
  atWorkshop: (id: string) => request<DriverOrder>("POST", `/driver/orders/${id}/at-workshop`),
  outForDelivery: (id: string) => request<DriverOrder>("POST", `/driver/orders/${id}/out-for-delivery`),
  /** One photo of the handover at the door; send the returned keys as photoKeys with delivered. */
  uploadDeliveryPhoto: (file: Blob, filename = "photo.jpg") => {
    const body = new FormData();
    body.append("file", file, filename);
    return request<PhotoUpload>("POST", "/driver/uploads/delivery-photos", { body });
  },
  delivered: (id: string, body: DeliverRequest) =>
    request<DriverOrder>("POST", `/driver/orders/${id}/delivered`, { body }),

  /** The customer paid the shop's UPI QR at the door; the shop confirms it in admin. Nothing is paid until then. */
  recordShopUpi: (id: string, body: ShopUpiRequest) =>
    request<ShopUpiPayment>("POST", `/driver/orders/${id}/payments/upi-shop`, { body }),

  summary: (date: string) => request<DriverSummary>("GET", "/driver/summary", { query: { date } }),

  cash: () => request<DriverCash>("GET", "/driver/cash"),
  handOverCash: (amountPaise: number, method: CashHandoverMethod = "CASH") =>
    request<CashHandover>("POST", "/driver/cash/handovers", { body: { amountPaise, method } }),
  route: (date: string) => request<DriverRoute>("GET", "/driver/route", { query: { date } }),
};

/** React Query keys, so realtime events can refresh exactly the lists they affect. */
export const keys = {
  activeTasks: ["tasks", "active"] as const,
  historyTasks: ["tasks", "history"] as const,
  offers: ["offers"] as const,
  order: (id: string) => ["order", id] as const,
  summaryAll: ["summary"] as const,
  summary: (date: string) => ["summary", date] as const,
  cash: ["cash"] as const,
  route: (date: string) => ["route", date] as const,
  me: ["me"] as const,
  config: ["config"] as const,
  catalog: ["catalog"] as const,
  quote: (id: string, revision: number | undefined, lines: string) => ["quote", id, revision, lines] as const,
};
