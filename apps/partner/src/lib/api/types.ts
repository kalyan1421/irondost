import type { components } from "./schema";
import type { PendingDriverOrderFields } from "./pending-types";

type S = components["schemas"];

export type User = S["UserDto"];
export type Me = S["MeDto"];
export type PublicConfig = S["PublicConfigDto"];
export type Offer = S["OfferDto"];
export type OrderItem = S["OrderItemDto"];
export type OrderAddress = S["OrderAddressDto"];
export type PersonRef = S["PersonRefDto"];
export type OrderStatus = S["OrderDto"]["status"];
export type TimeSlot = S["OrderDto"]["pickupSlot"];
export type PaymentMethod = S["OrderDto"]["paymentMethod"];
export type PaymentStatus = S["OrderDto"]["paymentStatus"];
export type DispatchLeg = S["OfferDto"]["leg"];
export type ItemUnit = S["OrderItemDto"]["unit"];

/** The order as a partner sees it (GET /driver/tasks, GET /driver/orders/:id), with the fields still being added. */
export type DriverOrder = S["OrderDto"] & PendingDriverOrderFields;

export type { DeliverRequest, DriverSummary, DriverSummaryJob } from "./pending-types";
