import type { components } from "./schema";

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

/** The order as a partner sees it (GET /driver/tasks, GET /driver/orders/:id). */
export type DriverOrder = S["OrderDto"];

export type DeliverRequest = S["DeliverDto"];
export type OrderAdjustment = S["OrderAdjustmentDto"];
export type OrderIntake = S["OrderIntakeDto"];
export type PickupPhotosRequest = S["PickupPhotosDto"];
export type PhotoUpload = S["IntakePhotoUploadDto"];
export type ItemsRequest = S["UpdateItemsDto"];
export type ItemsQuote = S["ItemEditPreviewDto"];
export type CatalogCategory = S["CatalogCategoryDto"];
export type CatalogItem = S["CatalogItemDto"];
export type DriverSummary = S["DriverSummaryDto"];
export type DriverSummaryJob = S["DriverSummaryJobDto"];
export type DriverCash = S["DriverCashDto"];
export type CashHandover = S["CashHandoverDto"];
export type CashHandoverMethod = S["CashHandoverMethod"];
export type ShopUpiRequest = S["RecordUpiShopDto"];
export type ShopUpiPayment = S["PaymentDto"];
export type CashCollection = S["CashCollectionDto"];
export type DriverRoute = S["DriverRouteDto"];
export type RouteStop = S["RouteStopDto"];

/** `details` of a 422 DELIVERY_CODE_WRONG. */
export interface DeliveryCodeWrongDetails {
  attemptsLeft: number;
}
