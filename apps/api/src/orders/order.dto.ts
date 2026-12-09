import { ApiProperty, ApiPropertyOptional, OmitType } from '@nestjs/swagger';
import { Transform, Type } from 'class-transformer';
import {
  ArrayMaxSize,
  ArrayMinSize,
  ArrayUnique,
  IsArray,
  IsBoolean,
  IsEnum,
  IsIn,
  IsInt,
  IsObject,
  IsOptional,
  IsString,
  IsUUID,
  Matches,
  Max,
  MaxLength,
  Min,
  MinLength,
  ValidateNested,
} from 'class-validator';
import { PageQueryDto } from '../common/pagination.js';
import { MaxCodePoints } from '../common/validators.js';
import { customerPhone } from '../common/phone.js';
import { fromDbDate } from '../common/time.js';
import type {
  Order,
  OrderAdjustment,
  OrderCarePhoto,
  OrderDeliveryPhoto,
  OrderEvent,
  OrderIntakePhoto,
  OrderItem,
  OrderRating,
  Payment,
  Refund,
  User,
} from '../generated/prisma/client.js';
import {
  ItemUnit,
  AdjustmentStatus,
  OrderSource,
  OrderStatus,
  PaymentMethod,
  PaymentProvider,
  PaymentStatus,
  RefundMethod,
  RefundStatus,
  Role,
  TimeSlot,
} from '../generated/prisma/enums.js';
import { slotLabel } from '../scheduling/schedule-rules.js';
import { CARE_NOTE_MAX, CARE_PHOTOS_PER_ORDER, carePhotoUrl } from './care-note.js';
import { INTAKE_NOTE_MAX, INTAKE_PHOTOS_PER_ORDER, intakePhotoUrl } from './intake.js';
import { REFERRAL_CODE_PATTERN, REFERRAL_ERRORS, type ReferralError } from '../referrals/referral-codes.js';
import { nextStatuses, type ActorKind } from './order-state.js';
import { refundablePaise } from './refund-due.js';
import { DUE_STATES, dueStateOf, type DueState } from '../dues/dues-rules.js';
import { canReschedule, reschedulesRemaining } from './reschedule.js';
import { canRate } from '../ratings/rating-rules.js';
import { photoUrl } from '../uploads/photo-links.js';
import { deliveryTooSoon } from '../scheduling/turnaround.js';
import { adjustmentExpressFeePaise } from './express.js';
import { DELIVERY_CODE_PATTERN, deliveryCodeLocked, visibleDeliveryCode } from './delivery-code.js';
import { DELIVERY_PHOTOS_PER_ORDER } from './delivery-photos.js';

// ───────────── Requests ─────────────

export class OrderLineInput {
  @ApiProperty()
  @IsUUID()
  catalogItemId!: string;

  @ApiProperty({ minimum: 1, maximum: 500 })
  @IsInt()
  @Min(1)
  @Max(500)
  quantity!: number;
}

const upper = ({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim().toUpperCase() : value);

export class QuoteRequestDto {
  @ApiProperty({ type: [OrderLineInput] })
  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(50)
  @ValidateNested({ each: true })
  @Type(() => OrderLineInput)
  items!: OrderLineInput[];

  @ApiPropertyOptional({ example: 'FIRST50' })
  @IsOptional()
  @Transform(upper)
  @IsString()
  @MaxLength(20)
  promoCode?: string;

  @ApiPropertyOptional({
    example: 'RAVI7K2Q',
    maxLength: 32,
    description:
      "A friend's referral code (from an irondost.in/r/<code> link). Gives ₹50 off the customer's first order. " +
      'An unusable code never blocks the order: it is dropped and reported in referralError. A typed promoCode replaces ' +
      'the referral discount, but the referral is still recorded.',
  })
  @IsOptional()
  @Transform(upper)
  @IsString()
  @Matches(REFERRAL_CODE_PATTERN, { message: 'referralCode must be 1–32 letters, digits, "-" or "_"' })
  referralCode?: string;

  @ApiPropertyOptional({
    default: false,
    description:
      'Express (next-day) order: delivered config.expressTurnaroundHours after pickup, with an Express charge of ' +
      'config.expressSurchargePercent of the items subtotal (before any coupon), at least config.expressMinFeePaise. ' +
      'Only when Express is switched on and every category in the basket allows it; otherwise 400 EXPRESS_NOT_AVAILABLE.',
  })
  @IsOptional()
  @IsBoolean()
  express?: boolean;
}

export class PlaceOrderDto extends QuoteRequestDto {
  @ApiProperty({ example: '2026-10-05', description: 'IST calendar date' })
  @Matches(/^\d{4}-\d{2}-\d{2}$/)
  pickupDate!: string;

  @ApiProperty({ enum: TimeSlot, enumName: 'TimeSlot' })
  @IsEnum(TimeSlot)
  pickupSlot!: TimeSlot;

  @ApiProperty({ example: '2026-10-06' })
  @Matches(/^\d{4}-\d{2}-\d{2}$/)
  deliveryDate!: string;

  @ApiProperty({ enum: TimeSlot, enumName: 'TimeSlot' })
  @IsEnum(TimeSlot)
  deliverySlot!: TimeSlot;

  @ApiProperty()
  @IsUUID()
  pickupAddressId!: string;

  @ApiPropertyOptional({ description: 'Defaults to the pickup address' })
  @IsOptional()
  @IsUUID()
  deliveryAddressId?: string;

  @ApiProperty({ enum: PaymentMethod, enumName: 'PaymentMethod' })
  @IsEnum(PaymentMethod)
  paymentMethod!: PaymentMethod;

  @ApiPropertyOptional({ example: 'Please call before arriving' })
  @IsOptional()
  @IsString()
  @MaxLength(500)
  instructions?: string;

  @ApiPropertyOptional({
    example: 'Red silk saree: stain on the pallu',
    maxLength: CARE_NOTE_MAX,
    description: 'What the workshop should know about the clothes (stains, delicate fabric). Separate from instructions, which are for the pickup partner.',
  })
  @IsOptional()
  @Transform(({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value))
  @IsString()
  @MaxLength(CARE_NOTE_MAX)
  careNote?: string;

  @ApiPropertyOptional({
    type: [String],
    maxItems: CARE_PHOTOS_PER_ORDER,
    description: 'Photos of the clothes: URLs returned by POST /v1/me/uploads/care-photos for this customer, each used once and not yet on an order.',
  })
  @IsOptional()
  @IsArray()
  @ArrayMaxSize(CARE_PHOTOS_PER_ORDER)
  @ArrayUnique()
  @IsString({ each: true })
  @MaxLength(500, { each: true })
  carePhotoUrls?: string[];
}

/** What staff counted when they picked the clothes up. Allowed from PICKUP_ASSIGNED to PROCESSING; saving again replaces it. */
export class RecordIntakeDto {
  @ApiProperty({ minimum: 1, maximum: 1000, example: 14, description: 'Pieces counted at pickup' })
  @IsInt()
  @Min(1)
  @Max(1000)
  count!: number;

  @ApiPropertyOptional({ maxLength: INTAKE_NOTE_MAX, example: '1 shirt has a torn pocket' })
  @IsOptional()
  @Transform(({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value))
  @IsString()
  @MaxCodePoints(INTAKE_NOTE_MAX)
  note?: string;

  @ApiProperty({
    type: [String],
    maxItems: INTAKE_PHOTOS_PER_ORDER,
    description: 'Keys returned by POST /v1/admin/uploads/intake-photos, not yet on another order. Replaces the saved photos.',
  })
  @IsArray()
  @ArrayMaxSize(INTAKE_PHOTOS_PER_ORDER)
  @ArrayUnique()
  @IsString({ each: true })
  @MaxLength(200, { each: true })
  photoKeys!: string[];
}

/**
 * The pickup partner's photos of the clothes at the door (1 to 5, keys from POST /v1/driver/uploads/pickup-photos).
 * Saving again replaces the photos and note. They are recorded as the order's intake, with the booked pieces as the count.
 */
export class PickupPhotosDto {
  @ApiProperty({
    type: [String],
    minItems: 1,
    maxItems: INTAKE_PHOTOS_PER_ORDER,
    description: 'Keys returned by POST /v1/driver/uploads/pickup-photos, not yet on another order. Replaces the saved photos.',
  })
  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(INTAKE_PHOTOS_PER_ORDER)
  @ArrayUnique()
  @IsString({ each: true })
  @MaxLength(200, { each: true })
  photoKeys!: string[];

  @ApiPropertyOptional({ maxLength: INTAKE_NOTE_MAX, example: '1 shirt has a torn pocket' })
  @IsOptional()
  @Transform(({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value))
  @IsString()
  @MaxCodePoints(INTAKE_NOTE_MAX)
  note?: string;
}

export class OrderDeliverySlotsQuery {
  @ApiProperty({ example: '2026-10-05', description: 'The (new) pickup date the delivery must follow' })
  @Matches(/^\d{4}-\d{2}-\d{2}$/)
  pickupDate!: string;

  @ApiProperty({ enum: TimeSlot, enumName: 'TimeSlot' })
  @IsEnum(TimeSlot)
  pickupSlot!: TimeSlot;

  @ApiPropertyOptional({ default: 7, minimum: 1, maximum: 31 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(31)
  days: number = 7;
}

/** The shortest typed reason staff must give to go past the service area or a full pickup window. */
export const OVERRIDE_REASON_MIN = 5;

/** A phone order takes a care note but no photos (staff cannot upload on the customer's behalf). */
export class AdminPlaceOrderDto extends OmitType(PlaceOrderDto, ['carePhotoUrls'] as const) {
  @ApiProperty()
  @IsUUID()
  customerId!: string;

  @ApiPropertyOptional({
    description:
      'The customer has a delivered order still unpaid: without this the order is refused (409 DUES_OUTSTANDING). Set it to book ' +
      'anyway; it is written to the audit log.',
  })
  @IsOptional()
  @IsBoolean()
  ignoreDues?: boolean;

  @ApiPropertyOptional({
    example: 'Pays monthly in cash',
    description: 'Why staff booked past unpaid dues. Written to the audit log with ignoreDues; ignored when nothing is due.',
  })
  @IsOptional()
  @Transform(({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value))
  @IsString()
  @MinLength(3)
  @MaxLength(300)
  ignoreDuesReason?: string;

  @ApiPropertyOptional({
    example: 'Regular customer, our partner passes that way daily',
    description:
      'Needed when the pickup or delivery address is outside the service area (ADDRESS_NOT_SERVICEABLE). Stored on the order and in the audit log. Ignored when the address is inside.',
  })
  @IsOptional()
  @Transform(({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value))
  @IsString()
  @MinLength(OVERRIDE_REASON_MIN)
  @MaxLength(300)
  outsideAreaReason?: string;

  @ApiPropertyOptional({
    example: 'Customer is away on other days',
    description:
      'Needed when the pickup window is already full (SLOT_FULL). Stored on the order and in the audit log. Ignored when the window has room.',
  })
  @IsOptional()
  @Transform(({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value))
  @IsString()
  @MinLength(OVERRIDE_REASON_MIN)
  @MaxLength(300)
  capacityOverrideReason?: string;
}

export class CancelOrderDto {
  @ApiPropertyOptional({ example: 'Changed my plans' })
  @IsOptional()
  @IsString()
  @MaxLength(300)
  reason?: string;
}

export class RescheduleOrderDto {
  @ApiProperty({ example: '2026-10-05', description: 'New pickup date (IST calendar date)' })
  @Matches(/^\d{4}-\d{2}-\d{2}$/)
  pickupDate!: string;

  @ApiProperty({ enum: TimeSlot, enumName: 'TimeSlot' })
  @IsEnum(TimeSlot)
  pickupSlot!: TimeSlot;

  @ApiProperty({
    example: '2026-10-06',
    description: 'Delivery date. Send the current one to keep it; it is accepted only if it still follows the new pickup by the minimum turnaround.',
  })
  @Matches(/^\d{4}-\d{2}-\d{2}$/)
  deliveryDate!: string;

  @ApiProperty({ enum: TimeSlot, enumName: 'TimeSlot' })
  @IsEnum(TimeSlot)
  deliverySlot!: TimeSlot;
}

export class UpdateItemsDto {
  @ApiPropertyOptional({ description: 'Revision displayed when this edit was started. A stale edit returns ORDER_CHANGED.' })
  @IsOptional() @IsInt() @Min(0)
  expectedRevision?: number;
  @ApiProperty({ type: [OrderLineInput] })
  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(50)
  @ValidateNested({ each: true })
  @Type(() => OrderLineInput)
  items!: OrderLineInput[];

  @ApiPropertyOptional({ example: '2 extra shirts counted at pickup' })
  @IsOptional()
  @IsString()
  @MaxLength(300)
  note?: string;
}

export class CollectedUpiDto {
  @ApiPropertyOptional({
    description: 'The UPI transaction reference (4 to 40 letters, digits, - or _), when noted.',
    example: '432198765012',
  })
  @IsOptional()
  @Transform(({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() || undefined : value))
  @IsString()
  @Matches(/^[A-Za-z0-9_-]{4,40}$/, { message: 'reference must be 4 to 40 letters, digits, - or _' })
  reference?: string;
}

export class ChangeStatusDto {
  @ApiProperty({ enum: OrderStatus, enumName: 'OrderStatus' })
  @IsEnum(OrderStatus)
  status!: OrderStatus;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(300)
  note?: string;

  @ApiPropertyOptional({
    description: 'With status DELIVERED: the partner or staff collected the balance in cash, so record it with the delivery.',
  })
  @IsOptional()
  @IsBoolean()
  collectedCash?: boolean;

  @ApiPropertyOptional({
    type: CollectedUpiDto,
    description:
      'With status DELIVERED: staff received the balance by UPI at the door, so record it as captured with the delivery. ' +
      'Cannot be combined with collectedCash.',
  })
  @IsOptional()
  @IsObject()
  @ValidateNested()
  @Type(() => CollectedUpiDto)
  collectedUpi?: CollectedUpiDto;

  @ApiPropertyOptional({
    description:
      'With status CANCELLED: the partner had already travelled, so keep the travel charge. It is not refunded and the ' +
      'refund due is reduced by it. Without it, everything paid is refunded, the charge included.',
  })
  @IsOptional()
  @IsBoolean()
  keepTravelCharge?: boolean;

  @ApiPropertyOptional({
    example: '4821',
    description: "With status DELIVERED: the customer's 4-digit delivery code. Without it, `reason` is required.",
  })
  @IsOptional()
  @Matches(DELIVERY_CODE_PATTERN, { message: 'code must be exactly 4 digits' })
  code?: string;

  @ApiPropertyOptional({
    minLength: 3,
    maxLength: 300,
    example: 'Customer could not find the code; confirmed by phone',
    description: 'With status DELIVERED and no code: why the order is delivered without the code (kept on the order and in the audit log).',
  })
  @IsOptional()
  @IsString()
  @MinLength(3)
  @MaxLength(300)
  reason?: string;

  @ApiPropertyOptional({
    type: [String],
    maxItems: DELIVERY_PHOTOS_PER_ORDER,
    description:
      'With status DELIVERED: 0 to 3 handover photo keys from POST /v1/admin/uploads/delivery-photos, uploaded by this staff ' +
      'member in the last 12 hours and not on another order.',
  })
  @IsOptional()
  @IsArray()
  @ArrayMaxSize(DELIVERY_PHOTOS_PER_ORDER)
  @IsString({ each: true })
  @MaxLength(200, { each: true })
  photoKeys?: string[];
}

export const ORDER_SCOPES = ['active', 'past'] as const;
export type OrderScope = (typeof ORDER_SCOPES)[number];

export class CustomerOrdersQuery extends PageQueryDto {
  @ApiPropertyOptional({ enum: ORDER_SCOPES, description: 'active = not yet delivered or cancelled; past = delivered or cancelled; omit for all' })
  @IsOptional()
  @IsIn(ORDER_SCOPES)
  scope?: OrderScope;
}

export class AdminOrdersQuery extends PageQueryDto {
  @ApiPropertyOptional() @IsOptional() @Matches(/^\d{4}-\d{2}-\d{2}$/) createdFrom?: string;
  @ApiPropertyOptional() @IsOptional() @Matches(/^\d{4}-\d{2}-\d{2}$/) createdTo?: string;
  @ApiPropertyOptional() @IsOptional() @Matches(/^\d{4}-\d{2}-\d{2}$/) deliveryFrom?: string;
  @ApiPropertyOptional() @IsOptional() @Matches(/^\d{4}-\d{2}-\d{2}$/) deliveryTo?: string;
  @ApiPropertyOptional() @IsOptional() @Transform(({ value }) => value === true || value === 'true') @IsBoolean() excludeCancelled?: boolean;
  @ApiPropertyOptional() @IsOptional() @Transform(({ value }) => value === true || value === 'true') @IsBoolean() approvalPending?: boolean;
  @ApiPropertyOptional() @IsOptional() @Transform(({ value }) => value === true || value === 'true') @IsBoolean() unpaid?: boolean;
  @ApiPropertyOptional({ enum: ['pickup', 'delivery'] }) @IsOptional() @IsIn(['pickup', 'delivery']) overdue?: 'pickup' | 'delivery';
  @ApiPropertyOptional({ enum: OrderStatus, enumName: 'OrderStatus', isArray: true })
  @IsOptional()
  @Transform(({ value }: { value: unknown }) => (typeof value === 'string' ? value.split(',') : value))
  @IsArray()
  @IsEnum(OrderStatus, { each: true })
  status?: OrderStatus[];

  @ApiPropertyOptional({ description: 'Order number, customer phone or name' })
  @IsOptional()
  @IsString()
  @MaxLength(60)
  search?: string;

  @ApiPropertyOptional({ example: '2026-10-01', description: 'Pickup date from (IST)' })
  @IsOptional()
  @Matches(/^\d{4}-\d{2}-\d{2}$/)
  pickupFrom?: string;

  @ApiPropertyOptional({ example: '2026-10-31', description: 'Pickup date to (IST, inclusive)' })
  @IsOptional()
  @Matches(/^\d{4}-\d{2}-\d{2}$/)
  pickupTo?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsUUID()
  customerId?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsUUID()
  driverId?: string;

  @ApiPropertyOptional({ description: 'Only orders where automatic dispatch found no driver' })
  @IsOptional()
  @Transform(({ value }: { value: unknown }) => value === 'true' || value === true)
  dispatchFailed?: boolean;

  @ApiPropertyOptional({ description: 'Only orders where the customer is owed money back (cancelled after paying, or overpaid)' })
  @IsOptional()
  @Transform(({ value }: { value: unknown }) => value === 'true' || value === true)
  refundDue?: boolean;

  @ApiPropertyOptional({ description: 'Only Express (next-day) orders' })
  @IsOptional()
  @Transform(({ value }: { value: unknown }) => value === 'true' || value === true)
  express?: boolean;
}

// ───────────── Responses ─────────────

export class QuoteLineDto {
  @ApiProperty() catalogItemId!: string;
  @ApiProperty() name!: string;
  @ApiProperty({ enum: ItemUnit, enumName: 'ItemUnit' }) unit!: ItemUnit;
  @ApiProperty() unitPricePaise!: number;
  @ApiProperty() quantity!: number;
  @ApiProperty() lineTotalPaise!: number;
}

export class QuoteDto {
  @ApiProperty({ type: [QuoteLineDto] }) lines!: QuoteLineDto[];
  @ApiProperty() subtotalPaise!: number;
  @ApiProperty() discountPaise!: number;
  /** The flat travel charge: 0 once the items total (before any coupon) reaches the free-from amount. */
  @ApiProperty() deliveryFeePaise!: number;
  /** The Express charge when the quote asked for Express; 0 otherwise. Included in totalPaise. */
  @ApiProperty() expressFeePaise!: number;
  /** This basket can be booked as Express now (Express is on and every category in it allows it). */
  @ApiProperty() expressAvailable!: boolean;
  @ApiProperty() totalPaise!: number;
  /** How much more of clothes (items total before any coupon) makes travel free. Null when travel is already free or there is no threshold. */
  @ApiProperty({ nullable: true, type: Number }) freeTravelShortfallPaise!: number | null;
  @ApiProperty({ nullable: true, type: String }) promoCode!: string | null;
  /** Why the promo code was not applied, if it was not. */
  @ApiProperty({
    nullable: true,
    type: String,
    enum: ['PROMO_NOT_FOUND', 'PROMO_EXPIRED', 'PROMO_LIMIT_REACHED', 'PROMO_MIN_ORDER'],
  })
  promoError!: string | null;
  @ApiProperty({ nullable: true, type: Number }) promoShortfallPaise!: number | null;
  @ApiProperty({ nullable: true, type: Number }) minOrderShortfallPaise!: number | null;
  @ApiProperty() canPlaceOrder!: boolean;
  /** The friend's referral discount is in discountPaise. False when no code was sent, it was unusable, or a promo code replaced it. */
  @ApiProperty() referralApplied!: boolean;
  /** Why the referral code was not used. Never blocks the order (canPlaceOrder ignores it). */
  @ApiProperty({ nullable: true, type: String, enum: REFERRAL_ERRORS, enumName: 'ReferralError' })
  referralError!: ReferralError | null;
}

export class OrderAddressDto {
  @ApiProperty() label!: string;
  @ApiProperty() formatted!: string;
  @ApiProperty() houseNo!: string;
  @ApiProperty({ nullable: true, type: String }) building!: string | null;
  @ApiProperty() street!: string;
  @ApiProperty({ nullable: true, type: String }) area!: string | null;
  @ApiProperty({ nullable: true, type: String }) landmark!: string | null;
  @ApiProperty() city!: string;
  @ApiProperty() state!: string;
  @ApiProperty() pincode!: string;
  @ApiProperty({ nullable: true, type: Number }) latitude!: number | null;
  @ApiProperty({ nullable: true, type: Number }) longitude!: number | null;
  @ApiProperty({ nullable: true, type: String }) contactName!: string | null;
  @ApiProperty() contactPhone!: string;
}

export class OrderItemDto {
  @ApiProperty() id!: string;
  @ApiProperty({ nullable: true, type: String }) catalogItemId!: string | null;
  @ApiProperty() name!: string;
  @ApiProperty({ enum: ItemUnit, enumName: 'ItemUnit' }) unit!: ItemUnit;
  @ApiProperty() unitPricePaise!: number;
  @ApiProperty() quantity!: number;
  @ApiProperty() lineTotalPaise!: number;
}

export class PersonRefDto {
  @ApiProperty() id!: string;
  @ApiProperty({ nullable: true, type: String }) name!: string | null;
  @ApiProperty({ nullable: true, type: String }) phone!: string | null;
}

export class OrderEventDto {
  @ApiProperty({ enum: OrderStatus, enumName: 'OrderStatus', nullable: true }) fromStatus!: OrderStatus | null;
  @ApiProperty({ enum: OrderStatus, enumName: 'OrderStatus' }) toStatus!: OrderStatus;
  @ApiProperty({ enum: Role, enumName: 'Role', nullable: true }) actorRole!: Role | null;
  @ApiProperty({ nullable: true, type: String }) note!: string | null;
  @ApiProperty() createdAt!: Date;
}

export class StaffRefDto {
  @ApiProperty() id!: string;
  @ApiProperty({ nullable: true, type: String }) name!: string | null;
}

/** Money returned to the customer. */
export class RefundDto {
  @ApiProperty() id!: string;
  @ApiProperty() amountPaise!: number;
  @ApiProperty({ enum: RefundMethod, enumName: 'RefundMethod' }) method!: RefundMethod;
  /** PENDING: Razorpay is still sending it. Only PENDING and PROCESSED count toward refundedPaise. */
  @ApiProperty({ enum: RefundStatus, enumName: 'RefundStatus' }) status!: RefundStatus;
  /** Staff note to the customer. */
  @ApiProperty() note!: string;
  @ApiProperty() createdAt!: Date;
  @ApiProperty({ nullable: true, type: Date }) processedAt!: Date | null;
  @ApiProperty({ nullable: true, type: String }) failureReason!: string | null;
  /** Staff member who issued it. Admin view only. */
  @ApiPropertyOptional({ type: StaffRefDto, nullable: true }) createdBy?: StaffRefDto | null;
}

/** The customer's rating of a delivered order. */
export class OrderRatingDto {
  @ApiProperty({ minimum: 1, maximum: 5 }) stars!: number;
  @ApiProperty({ nullable: true, type: String }) comment!: string | null;
  @ApiProperty() createdAt!: Date;
  @ApiProperty() updatedAt!: Date;
}

/** What staff counted at pickup. */
export class OrderIntakeDto {
  @ApiProperty({ example: 14 }) count!: number;
  @ApiProperty({ nullable: true, type: String }) note!: string | null;
  /** Full-size photo URLs, oldest first. */
  @ApiProperty({ type: [String] }) photoUrls!: string[];
  /** Admin and partner views only: the storage keys of the photos, in the same order, to send back when saving again. */
  @ApiPropertyOptional({ type: [String] }) photoKeys?: string[];
  @ApiProperty() recordedAt!: Date;
  /** Staff member who recorded it. Admin view only. */
  @ApiPropertyOptional({ type: StaffRefDto, nullable: true }) recordedBy?: StaffRefDto | null;
}

/** A photo the delivery partner took at the handover. */
export class DeliveryPhotoDto {
  /** Full-size URL: a short-lived signed link when photos are private. */
  @ApiProperty() url!: string;
  @ApiProperty() takenAt!: Date;
  /** The partner who took it. Admin view only. */
  @ApiPropertyOptional({ type: StaffRefDto, nullable: true }) takenBy?: StaffRefDto | null;
}

/** Proof of the handover at the customer's door. */
export class OrderDeliveryDto {
  /** Oldest first; at least one on every order a partner marked delivered since photos were required. */
  @ApiProperty({ type: [DeliveryPhotoDto] }) photos!: DeliveryPhotoDto[];
}

export class OrderDto {
  @ApiPropertyOptional() revision?: number;
  @ApiPropertyOptional({ type: () => [OrderAdjustmentDto] }) adjustments?: OrderAdjustmentDto[];
  @ApiProperty() id!: string;
  @ApiProperty({ example: 'LD001042' }) orderNumber!: string;
  @ApiProperty({ enum: OrderStatus, enumName: 'OrderStatus' }) status!: OrderStatus;
  @ApiProperty({ enum: OrderSource, enumName: 'OrderSource' }) source!: OrderSource;
  @ApiProperty() pickupDate!: string;
  @ApiProperty({ enum: TimeSlot, enumName: 'TimeSlot' }) pickupSlot!: TimeSlot;
  @ApiProperty() pickupSlotLabel!: string;
  @ApiProperty() deliveryDate!: string;
  @ApiProperty({ enum: TimeSlot, enumName: 'TimeSlot' }) deliverySlot!: TimeSlot;
  @ApiProperty() deliverySlotLabel!: string;
  @ApiProperty({ type: OrderAddressDto }) pickupAddress!: OrderAddressDto;
  @ApiProperty({ type: OrderAddressDto }) deliveryAddress!: OrderAddressDto;
  @ApiProperty({ nullable: true, type: String }) instructions!: string | null;
  /** What the customer told the workshop about their clothes. Separate from instructions, which are for the pickup partner. */
  @ApiProperty({ nullable: true, type: String }) careNote!: string | null;
  /** Photos that came with the care note, oldest first. Full-size URLs. */
  @ApiProperty({ type: [String] }) carePhotoUrls!: string[];
  @ApiProperty({ type: [OrderItemDto] }) items!: OrderItemDto[];
  @ApiProperty() subtotalPaise!: number;
  @ApiProperty() discountPaise!: number;
  @ApiProperty() deliveryFeePaise!: number;
  /** Express (next-day) order: due back turnaroundHours (the Express hours) after pickup. */
  @ApiProperty() isExpress!: boolean;
  /**
   * The Express charge, part of totalPaise (total = subtotal − discount + delivery fee + Express charge). 0 when not Express.
   * Recomputed from the new subtotal when items change; an Express order stays Express even if a service that is not
   * Express-allowed is added after booking.
   */
  @ApiProperty() expressFeePaise!: number;
  @ApiProperty() totalPaise!: number;
  @ApiProperty() paidPaise!: number;
  /** Sum of PENDING and PROCESSED refunds. */
  @ApiProperty() refundedPaise!: number;
  /** What can still be refunded (paidPaise - refundedPaise, less the travel charge when it was kept). Admin view only. */
  @ApiPropertyOptional() refundablePaise?: number;
  /** Staff cancelled after the partner had already travelled, so the travel charge (deliveryFeePaise) was kept, not refunded. */
  @ApiProperty() travelChargeKept!: boolean;
  @ApiProperty() amountDuePaise!: number;
  @ApiProperty({
    enum: DUE_STATES,
    enumName: 'DueState',
    description:
      'NONE: nothing to pay now. PAY_AT_DELIVERY: a pay-on-delivery order that is not delivered yet and has money due. ' +
      'DUE_AFTER_DELIVERY: delivered and still unpaid (and not waived); booking a new order is refused until it is paid.',
  })
  dueState!: DueState;
  /** When staff waived the money still due on this delivered order. Admin view only. */
  @ApiPropertyOptional({ nullable: true, type: Date }) duesWaivedAt?: Date | null;
  /** Why staff waived it. Admin view only. */
  @ApiPropertyOptional({ nullable: true, type: String }) duesWaivedReason?: string | null;
  @ApiProperty({ nullable: true, type: String }) promoCode!: string | null;
  @ApiProperty({ enum: PaymentMethod, enumName: 'PaymentMethod' }) paymentMethod!: PaymentMethod;
  @ApiProperty({ enum: PaymentStatus, enumName: 'PaymentStatus' }) paymentStatus!: PaymentStatus;
  @ApiProperty({ type: PersonRefDto, nullable: true }) customer!: PersonRefDto | null;
  @ApiProperty({ type: PersonRefDto, nullable: true }) pickupDriver!: PersonRefDto | null;
  @ApiProperty({ type: PersonRefDto, nullable: true }) deliveryDriver!: PersonRefDto | null;
  /** Statuses the caller is allowed to move this order to. */
  @ApiProperty({ enum: OrderStatus, enumName: 'OrderStatus', isArray: true }) allowedNextStatuses!: OrderStatus[];
  @ApiProperty({ nullable: true, type: Date }) dispatchFailedAt!: Date | null;
  @ApiProperty({ nullable: true, type: String }) cancelReason!: string | null;
  @ApiProperty({ nullable: true, type: Date }) pickedUpAt!: Date | null;
  @ApiProperty({ nullable: true, type: Date }) deliveredAt!: Date | null;
  @ApiProperty({ nullable: true, type: Date }) cancelledAt!: Date | null;
  /** How many times the customer has moved the pickup or delivery time. */
  @ApiProperty() rescheduleCount!: number;
  /** Moves the customer has left on this order. */
  @ApiProperty() reschedulesRemaining!: number;
  /** Customer view: the pickup time can be changed now (not yet picked up, and moves remain). Always false for staff and partners. */
  @ApiProperty() canReschedule!: boolean;
  @ApiProperty() createdAt!: Date;
  @ApiProperty() updatedAt!: Date;
  @ApiPropertyOptional({ type: [OrderEventDto] }) events?: OrderEventDto[];
  /** Oldest first. Customer and admin views only. */
  @ApiPropertyOptional({ type: [RefundDto] }) refunds?: RefundDto[];
  /** Captured transactions only; excludes raw provider payloads and staff identities. */
  @ApiPropertyOptional({ type: () => [OrderPaymentDto] }) payments?: OrderPaymentDto[];
  /** Staff view only: why a phone order was placed for an address outside the service area. Null when it was inside. */
  @ApiPropertyOptional({ nullable: true, type: String }) areaOverrideReason?: string | null;
  /** Staff view only: why a phone order was booked into a pickup window that was already full. Null when there was room. */
  @ApiPropertyOptional({ nullable: true, type: String }) capacityOverrideReason?: string | null;
  /** The friend's referral code this (first) order was booked with. */
  @ApiProperty({ nullable: true, type: String }) referralCode!: string | null;
  /**
   * Hours from pickup to the earliest delivery, from the slowest service in the order (the Express hours on an Express
   * order). Null on orders booked before 2.2.
   */
  @ApiProperty({ nullable: true, type: Number }) turnaroundHours!: number | null;
  /**
   * Admin view only: the booked delivery is now sooner than the turnaround allows (items were changed after booking).
   * Staff should move it; nothing is moved automatically.
   */
  @ApiPropertyOptional() deliveryTooSoon?: boolean;
  /** The customer's rating. Null until rated. Customer and admin views (null for partners). */
  @ApiProperty({ type: OrderRatingDto, nullable: true }) rating!: OrderRatingDto | null;
  /** Customer view: the order can be rated or re-rated now (delivered within the last 14 days). */
  @ApiProperty() canRate!: boolean;
  /** Pieces and photos recorded at pickup. Null until staff record them. */
  @ApiProperty({ type: OrderIntakeDto, nullable: true }) intake!: OrderIntakeDto | null;
  /**
   * The handover photos the delivery partner took. On a single order (not list rows) for the customer who owns it, staff
   * and the order's delivery partner; null when there are none (staff deliveries and orders delivered before photos).
   */
  @ApiPropertyOptional({ type: OrderDeliveryDto, nullable: true }) delivery?: OrderDeliveryDto | null;
  /**
   * The customer's 4-digit delivery code, which the partner types in to mark the order delivered. Admin: always.
   * Customer: only while the order is READY_FOR_DELIVERY, DELIVERY_ASSIGNED or OUT_FOR_DELIVERY (null otherwise).
   * Partner: always null.
   */
  @ApiProperty({ nullable: true, type: String, example: '4821' }) deliveryCode!: string | null;
  /** Admin and partner views: 5 wrong codes were typed, so only staff can mark it delivered now (in admin). */
  @ApiPropertyOptional() deliveryCodeLocked?: boolean;
  /** Admin view only: why staff marked the order delivered without the code. Null otherwise. */
  @ApiPropertyOptional({ nullable: true, type: String }) deliveredWithoutCodeReason?: string | null;
}

export class OrderPaymentDto {
  @ApiProperty() id!: string;
  @ApiProperty({ enum: PaymentProvider, enumName: 'PaymentProvider' }) provider!: PaymentProvider;
  @ApiProperty() amountPaise!: number;
  @ApiProperty({ nullable: true, type: String }) reference!: string | null;
  @ApiProperty() capturedAt!: Date;
}

export class OrderAdjustmentDto {
  @ApiProperty() id!: string;
  @ApiProperty({ enum: AdjustmentStatus, enumName: 'AdjustmentStatus' }) status!: AdjustmentStatus;
  @ApiProperty() reason!: string;
  @ApiProperty() oldTotalPaise!: number;
  @ApiProperty() newTotalPaise!: number;
  @ApiProperty() subtotalPaise!: number;
  @ApiProperty() discountPaise!: number;
  @ApiProperty() deliveryFeePaise!: number;
  /** The Express charge in the proposed total (0 when the order is not Express). */
  @ApiProperty() expressFeePaise!: number;
  @ApiProperty({ type: () => [AdjustmentLineDto] }) itemsBefore!: AdjustmentLineDto[];
  @ApiProperty({ type: () => [AdjustmentLineDto] }) itemsAfter!: AdjustmentLineDto[];
  @ApiProperty() expiresAt!: Date;
  @ApiProperty({ nullable: true, type: Date }) decidedAt!: Date | null;
  @ApiProperty() createdAt!: Date;
}

export class AdjustmentLineDto {
  @ApiProperty({ nullable: true, type: String }) catalogItemId!: string | null;
  @ApiProperty() name!: string;
  @ApiProperty({ enum: ItemUnit, enumName: 'ItemUnit' }) unit!: ItemUnit;
  @ApiProperty() unitPricePaise!: number;
  @ApiProperty() quantity!: number;
  @ApiProperty() lineTotalPaise!: number;
}

export class ItemEditPreviewDto {
  @ApiProperty() revision!: number;
  @ApiProperty() oldTotalPaise!: number;
  @ApiProperty() newTotalPaise!: number;
  @ApiProperty() subtotalPaise!: number;
  @ApiProperty() discountPaise!: number;
  @ApiProperty() deliveryFeePaise!: number;
  /** The travel charge the order has now, so a screen can show it changing. */
  @ApiProperty() oldDeliveryFeePaise!: number;
  /** The Express charge on the new items (0 when the order is not Express). */
  @ApiProperty() expressFeePaise!: number;
  /** The Express charge the order has now. */
  @ApiProperty() oldExpressFeePaise!: number;
  @ApiProperty() requiresApproval!: boolean;
  @ApiProperty({ type: [QuoteLineDto] }) lines!: QuoteLineDto[];
}

export class OrderPageDto {
  @ApiProperty({ type: [OrderDto] }) items!: OrderDto[];
  @ApiProperty() page!: number;
  @ApiProperty() pageSize!: number;
  @ApiProperty() total!: number;
}

/** A person on an order: list rows read only these columns. */
export type PersonRow = Pick<User, 'id' | 'name' | 'phone' | 'contactPhone'>;

export type OrderWithRelations = Order & {
  items: OrderItem[];
  customer?: PersonRow | null;
  pickupDriver?: PersonRow | null;
  deliveryDriver?: PersonRow | null;
  events?: OrderEvent[];
  payments?: Payment[];
  adjustments?: OrderAdjustment[];
  carePhotos?: Pick<OrderCarePhoto, 'key'>[];
  rating?: OrderRating | null;
  intakePhotos?: Pick<OrderIntakePhoto, 'key'>[];
  intakeBy?: { id: string; name: string | null } | null;
  deliveryPhotos?: (Pick<OrderDeliveryPhoto, 'key' | 'createdAt'> & { uploadedBy?: { id: string; name: string | null } })[];
  refunds?: (Refund & { createdBy?: { id: string; name: string | null } | null })[];
};

const person = (u: PersonRow | null | undefined): PersonRefDto | null =>
  u ? { id: u.id, name: u.name, phone: customerPhone(u) } : null;

function toRefundDto(r: NonNullable<OrderWithRelations['refunds']>[number], viewer: ActorKind): RefundDto {
  return {
    id: r.id,
    amountPaise: r.amountPaise,
    method: r.method,
    status: r.status,
    note: r.note,
    createdAt: r.createdAt,
    processedAt: r.processedAt,
    failureReason: r.failureReason,
    ...(viewer === 'ADMIN' ? { createdBy: r.createdBy ? { id: r.createdBy.id, name: r.createdBy.name } : null } : {}),
  };
}

function toIntakeDto(o: OrderWithRelations, viewer: ActorKind): OrderIntakeDto | null {
  if (o.intakeCount === null || o.intakeAt === null) return null;
  return {
    count: o.intakeCount,
    note: o.intakeNote,
    photoUrls: (o.intakePhotos ?? []).map((p) => intakePhotoUrl(p.key)),
    recordedAt: o.intakeAt,
    // The pickup partner sends the keys back when they add or remove a photo at the door.
    ...(viewer === 'ADMIN' || viewer === 'DRIVER' ? { photoKeys: (o.intakePhotos ?? []).map((p) => p.key) } : {}),
    // Left out of list rows, which do not read who recorded it.
    ...(viewer === 'ADMIN' && o.intakeBy !== undefined ? { recordedBy: o.intakeBy ? { id: o.intakeBy.id, name: o.intakeBy.name } : null } : {}),
  };
}

/**
 * The handover photos, for a viewer allowed to see them: the customer (only their own orders reach here), staff, and the
 * order's delivery partner (not its pickup partner). Undefined when the photos were not read (list rows).
 */
function toDeliveryDto(o: OrderWithRelations, viewer: ActorKind, driverId?: string): OrderDeliveryDto | null | undefined {
  if (!o.deliveryPhotos) return undefined;
  if (viewer === 'DRIVER' && (driverId === undefined || o.deliveryDriverId !== driverId)) return null;
  if (o.deliveryPhotos.length === 0) return null;
  return {
    photos: o.deliveryPhotos.map((p) => ({
      url: photoUrl(p.key),
      takenAt: p.createdAt,
      ...(viewer === 'ADMIN' ? { takenBy: p.uploadedBy ? { id: p.uploadedBy.id, name: p.uploadedBy.name } : null } : {}),
    })),
  };
}

/** Statuses in which a partner's leg is still to do: they need to reach and call the customer. */
const DRIVER_ACTIVE_LEG: Record<'pickup' | 'delivery', readonly OrderStatus[]> = {
  pickup: [OrderStatus.PICKUP_ASSIGNED, OrderStatus.PICKED_UP],
  delivery: [OrderStatus.DELIVERY_ASSIGNED, OrderStatus.OUT_FOR_DELIVERY],
};

/**
 * The partner holds a leg of this order that is still to do. With `driverId`, only that partner's own legs count;
 * without it, any active leg does.
 */
export function driverJobActive(o: Pick<Order, 'status' | 'pickupDriverId' | 'deliveryDriverId'>, driverId?: string): boolean {
  const mine = (id: string | null) => id !== null && (driverId === undefined || id === driverId);
  return (
    (mine(o.pickupDriverId) && DRIVER_ACTIVE_LEG.pickup.includes(o.status)) ||
    (mine(o.deliveryDriverId) && DRIVER_ACTIVE_LEG.delivery.includes(o.status))
  );
}

/** A partner's finished job keeps the area (for their history) but not the customer's door or phone. */
function areaOnly(a: OrderAddressDto): OrderAddressDto {
  const area = [a.area, a.city].filter(Boolean).join(', ');
  return {
    label: a.label,
    formatted: area,
    houseNo: '',
    building: null,
    street: '',
    area: a.area,
    landmark: null,
    city: a.city,
    state: a.state,
    pincode: a.pincode,
    latitude: null,
    longitude: null,
    contactName: null,
    contactPhone: '',
  };
}

function paymentReferenceOf(p: Pick<Payment, 'provider' | 'razorpayPaymentId' | 'raw'>): string | null {
  if (p.razorpayPaymentId) return p.razorpayPaymentId;
  if (p.provider === PaymentProvider.UPI_SHOP && typeof p.raw === 'object' && p.raw !== null && !Array.isArray(p.raw)) {
    const ref = (p.raw as Record<string, unknown>).reference;
    return typeof ref === 'string' ? ref : null;
  }
  return null;
}

export interface OrderDtoOptions {
  /** Partner view: the partner asking. Their finished jobs (history) leave out the customer's name, phone and door. */
  driverId?: string;
}

export function toOrderDto(o: OrderWithRelations, viewer: ActorKind, now: Date = new Date(), opts: OrderDtoOptions = {}): OrderDto {
  const showRefunds = viewer === 'CUSTOMER' || viewer === 'ADMIN';
  const showRating = viewer === 'CUSTOMER' || viewer === 'ADMIN';
  // Customer contact details reach a partner only while their job is still to do.
  const redact = viewer === 'DRIVER' && !driverJobActive(o, opts.driverId);
  const address = (a: unknown) => (redact && a ? areaOnly(a as OrderAddressDto) : (a as OrderAddressDto));
  const customer = person(o.customer);
  return {
    id: o.id,
    revision: o.revision,
    ...(o.adjustments ? { adjustments: o.adjustments.map((a) => ({
      id: a.id, status: a.status, reason: a.reason, oldTotalPaise: a.oldTotalPaise, newTotalPaise: a.newTotalPaise,
      subtotalPaise: a.subtotalPaise, discountPaise: a.discountPaise, deliveryFeePaise: a.deliveryFeePaise,
      expressFeePaise: adjustmentExpressFeePaise(a),
      itemsBefore: a.itemsBefore as unknown as AdjustmentLineDto[], itemsAfter: a.itemsAfter as unknown as AdjustmentLineDto[],
      expiresAt: a.expiresAt, decidedAt: a.decidedAt, createdAt: a.createdAt,
    })) } : {}),
    orderNumber: o.orderNumber,
    status: o.status,
    source: o.source,
    pickupDate: fromDbDate(o.pickupDate),
    pickupSlot: o.pickupSlot,
    pickupSlotLabel: slotLabel(o.pickupSlot),
    deliveryDate: fromDbDate(o.deliveryDate),
    deliverySlot: o.deliverySlot,
    deliverySlotLabel: slotLabel(o.deliverySlot),
    pickupAddress: address(o.pickupAddress),
    deliveryAddress: address(o.deliveryAddress),
    instructions: o.instructions,
    careNote: o.careNote,
    // Signed links when photos are private: only build this for a viewer allowed to see the order.
    carePhotoUrls: (o.carePhotos ?? []).map((p) => carePhotoUrl(p.key)),
    items: o.items.map((i) => ({
      id: i.id,
      catalogItemId: i.catalogItemId,
      name: i.name,
      unit: i.unit,
      unitPricePaise: i.unitPricePaise,
      quantity: i.quantity,
      lineTotalPaise: i.lineTotalPaise,
    })),
    subtotalPaise: o.subtotalPaise,
    discountPaise: o.discountPaise,
    deliveryFeePaise: o.deliveryFeePaise,
    isExpress: o.isExpress,
    expressFeePaise: o.expressFeePaise,
    totalPaise: o.totalPaise,
    paidPaise: o.paidPaise,
    refundedPaise: o.refundedPaise,
    ...(viewer === 'ADMIN' ? { refundablePaise: refundablePaise(o) } : {}),
    travelChargeKept: o.travelChargeKept,
    amountDuePaise: Math.max(0, o.totalPaise - o.paidPaise),
    dueState: dueStateOf(o),
    ...(viewer === 'ADMIN' ? { duesWaivedAt: o.duesWaivedAt, duesWaivedReason: o.duesWaivedReason } : {}),
    promoCode: o.promoCode,
    paymentMethod: o.paymentMethod,
    paymentStatus: o.paymentStatus,
    customer: redact && customer ? { id: customer.id, name: null, phone: null } : customer,
    pickupDriver: person(o.pickupDriver),
    deliveryDriver: person(o.deliveryDriver),
    allowedNextStatuses: nextStatuses(o.status, viewer),
    dispatchFailedAt: o.dispatchFailedAt,
    cancelReason: o.cancelReason,
    pickedUpAt: o.pickedUpAt,
    deliveredAt: o.deliveredAt,
    cancelledAt: o.cancelledAt,
    rescheduleCount: o.rescheduleCount,
    reschedulesRemaining: reschedulesRemaining(o.rescheduleCount),
    canReschedule: viewer === 'CUSTOMER' && canReschedule(o.status, o.rescheduleCount),
    createdAt: o.createdAt,
    updatedAt: o.updatedAt,
    ...(o.events
      ? {
          events: o.events.map((e) => ({
            fromStatus: e.fromStatus,
            toStatus: e.toStatus,
            actorRole: e.actorRole,
            note: e.note,
            createdAt: e.createdAt,
          })),
        }
      : {}),
    ...(viewer === 'ADMIN' ? { areaOverrideReason: o.areaOverrideReason, capacityOverrideReason: o.capacityOverrideReason } : {}),
    referralCode: o.referralCode,
    turnaroundHours: o.turnaroundHours,
    ...(viewer === 'ADMIN' ? { deliveryTooSoon: deliveryTooSoon(o) } : {}),
    rating:
      showRating && o.rating
        ? { stars: o.rating.stars, comment: o.rating.comment, createdAt: o.rating.createdAt, updatedAt: o.rating.updatedAt }
        : null,
    canRate: viewer === 'CUSTOMER' && canRate(o.status, o.deliveredAt, now),
    intake: toIntakeDto(o, viewer),
    ...(o.deliveryPhotos ? { delivery: toDeliveryDto(o, viewer, opts.driverId) } : {}),
    deliveryCode: visibleDeliveryCode(o, viewer),
    ...(viewer === 'ADMIN' || viewer === 'DRIVER' ? { deliveryCodeLocked: deliveryCodeLocked(o) } : {}),
    ...(viewer === 'ADMIN' ? { deliveredWithoutCodeReason: o.deliveredWithoutCodeReason } : {}),
    ...(showRefunds && o.refunds ? { refunds: o.refunds.map((r) => toRefundDto(r, viewer)) } : {}),
    ...(showRefunds && o.payments ? { payments: o.payments.filter((p) => p.status === 'CAPTURED').map((p) => ({
      id: p.id, provider: p.provider, amountPaise: p.amountPaise,
      reference: paymentReferenceOf(p), capturedAt: p.capturedAt ?? p.updatedAt,
    })) } : {}),
  };
}
