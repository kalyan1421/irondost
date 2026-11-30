import { request } from "./client";
import type { DeliverRequest, DriverOrder, DriverSummary, Me, Offer, PublicConfig, User } from "./types";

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

  pickedUp: (id: string) => request<DriverOrder>("POST", `/driver/orders/${id}/picked-up`),
  atWorkshop: (id: string) => request<DriverOrder>("POST", `/driver/orders/${id}/at-workshop`),
  outForDelivery: (id: string) => request<DriverOrder>("POST", `/driver/orders/${id}/out-for-delivery`),
  delivered: (id: string, body: DeliverRequest) =>
    request<DriverOrder>("POST", `/driver/orders/${id}/delivered`, { body }),

  summary: (date: string) => request<DriverSummary>("GET", "/driver/summary", { query: { date } }),
};

/** React Query keys, so realtime events can refresh exactly the lists they affect. */
export const keys = {
  activeTasks: ["tasks", "active"] as const,
  historyTasks: ["tasks", "history"] as const,
  offers: ["offers"] as const,
  order: (id: string) => ["order", id] as const,
  summaryAll: ["summary"] as const,
  summary: (date: string) => ["summary", date] as const,
  me: ["me"] as const,
  config: ["config"] as const,
};
