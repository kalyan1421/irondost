import { ApiProperty, ApiPropertyOptional, PartialType } from '@nestjs/swagger';
import { Transform } from 'class-transformer';
import {
  ArrayMaxSize,
  IsArray,
  IsBoolean,
  IsEnum,
  IsIn,
  IsLatitude,
  IsLongitude,
  IsOptional,
  IsString,
  IsUUID,
  Length,
  Matches,
  MaxLength,
  ValidateIf,
} from 'class-validator';
import { blankToNull } from '../common/transforms.js';
import { fromDbDate } from '../common/time.js';
import type { DispatchOffer, Order, OrderItem } from '../generated/prisma/client.js';
import { DispatchLeg, OrderStatus, PaymentMethod, TimeSlot } from '../generated/prisma/enums.js';
import { DELIVERY_CODE_PATTERN } from '../orders/delivery-code.js';
import { DELIVERY_PHOTOS_PER_ORDER } from '../orders/delivery-photos.js';
import type { OrderAddressDto } from '../orders/order.dto.js';
import { slotLabel } from '../scheduling/schedule-rules.js';

export class SetOnlineDto {
  @ApiProperty()
  @IsBoolean()
  isOnline!: boolean;
}

export class LocationDto {
  @ApiProperty({ example: 17.4126 })
  @IsLatitude()
  latitude!: number;

  @ApiProperty({ example: 78.4482 })
  @IsLongitude()
  longitude!: number;
}

export class DeliverDto {
  @ApiProperty({
    example: '4821',
    description:
      "The customer's 4-digit delivery code. Wrong: 422 DELIVERY_CODE_WRONG with details.attemptsLeft. After 5 wrong " +
      'codes: 423 DELIVERY_CODE_LOCKED, and staff finish the delivery in admin.',
  })
  @IsString()
  @Matches(DELIVERY_CODE_PATTERN, { message: 'code must be exactly 4 digits' })
  code!: string;

  @ApiPropertyOptional({ description: 'Set true when cash for the amount due was collected' })
  @IsOptional()
  @IsBoolean()
  collectedCash?: boolean;

  @ApiPropertyOptional({
    type: [String],
    maxItems: DELIVERY_PHOTOS_PER_ORDER,
    description:
      'Photos of the handover: 1 to 3 keys from POST /v1/driver/uploads/delivery-photos, uploaded by this partner in the last ' +
      '12 hours and not on another order. Required: none gives 400 DELIVERY_PHOTO_REQUIRED, an unusable key 400 INVALID_PHOTO.',
  })
  @IsOptional()
  @IsArray()
  @ArrayMaxSize(DELIVERY_PHOTOS_PER_ORDER)
  @IsString({ each: true })
  @MaxLength(80, { each: true })
  photoKeys?: string[];

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(300)
  note?: string;
}

export class TasksQuery {
  @ApiPropertyOptional({ enum: ['active', 'history'], default: 'active' })
  @IsOptional()
  @IsIn(['active', 'history'])
  scope: 'active' | 'history' = 'active';
}

export class AssignDto {
  @ApiProperty({ enum: DispatchLeg, enumName: 'DispatchLeg' })
  @IsEnum(DispatchLeg)
  leg!: DispatchLeg;

  @ApiProperty()
  @IsUUID()
  driverId!: string;
}

export class UnassignDto {
  @ApiProperty({ enum: DispatchLeg, enumName: 'DispatchLeg' })
  @IsEnum(DispatchLeg)
  leg!: DispatchLeg;
}

const phoneTransform = ({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value);

export class CreateDriverDto {
  @ApiProperty({ example: '9876543210' })
  @Transform(phoneTransform)
  @IsString()
  @Length(10, 16)
  phone!: string;

  @ApiProperty({ example: 'Ravi Kumar' })
  @IsString()
  @Length(2, 80)
  name!: string;

  @ApiPropertyOptional({ example: 'TS09AB1234', nullable: true, type: String })
  @IsOptional()
  @Transform(blankToNull)
  @ValidateIf((_, v) => v !== null)
  @IsString()
  @MaxLength(20)
  vehicleNumber?: string | null;

  @ApiPropertyOptional({ nullable: true, type: String })
  @IsOptional()
  @Transform(blankToNull)
  @ValidateIf((_, v) => v !== null)
  @IsString()
  @MaxLength(30)
  licenseNumber?: string | null;
}

export class UpdateDriverDto extends PartialType(CreateDriverDto) {
  @ApiPropertyOptional()
  @IsOptional()
  @IsBoolean()
  isActive?: boolean;
}

/** What a driver sees before accepting: the area, not the exact address or phone. */
export class OfferDto {
  @ApiProperty() offerId!: string;
  @ApiProperty() orderId!: string;
  @ApiProperty() orderNumber!: string;
  @ApiProperty({ enum: DispatchLeg, enumName: 'DispatchLeg' }) leg!: DispatchLeg;
  @ApiProperty() expiresAt!: Date;
  @ApiProperty({ nullable: true, type: Number }) distanceKm!: number | null;
  @ApiProperty() area!: string;
  @ApiProperty() pincode!: string;
  @ApiProperty() date!: string;
  @ApiProperty({ enum: TimeSlot, enumName: 'TimeSlot' }) slot!: TimeSlot;
  @ApiProperty() slotLabel!: string;
  @ApiProperty() itemCount!: number;
  @ApiProperty() totalPaise!: number;
  @ApiProperty({ enum: PaymentMethod, enumName: 'PaymentMethod' }) paymentMethod!: PaymentMethod;
}

export function toOfferDto(o: DispatchOffer & { order: Order & { items: OrderItem[] } }): OfferDto {
  const pickup = o.leg === DispatchLeg.PICKUP;
  const address = (pickup ? o.order.pickupAddress : o.order.deliveryAddress) as unknown as OrderAddressDto;
  const slot = pickup ? o.order.pickupSlot : o.order.deliverySlot;
  return {
    offerId: o.id,
    orderId: o.orderId,
    orderNumber: o.order.orderNumber,
    leg: o.leg,
    expiresAt: o.expiresAt,
    distanceKm: o.distanceKm === null ? null : Math.round(o.distanceKm * 10) / 10,
    area: [address.area, address.city].filter(Boolean).join(', '),
    pincode: address.pincode,
    date: fromDbDate(pickup ? o.order.pickupDate : o.order.deliveryDate),
    slot,
    slotLabel: slotLabel(slot),
    itemCount: o.order.items.reduce((n, i) => n + i.quantity, 0),
    totalPaise: o.order.totalPaise,
    paymentMethod: o.order.paymentMethod,
  };
}

export class DriverListItemDto {
  @ApiProperty() id!: string;
  @ApiProperty() phone!: string;
  @ApiProperty({ nullable: true, type: String }) name!: string | null;
  @ApiProperty() isActive!: boolean;
  @ApiProperty() isOnline!: boolean;
  @ApiProperty({ nullable: true, type: String }) vehicleNumber!: string | null;
  @ApiProperty({ nullable: true, type: String }) licenseNumber!: string | null;
  @ApiProperty({ nullable: true, type: Number }) latitude!: number | null;
  @ApiProperty({ nullable: true, type: Number }) longitude!: number | null;
  @ApiProperty({ nullable: true, type: Date }) locationUpdatedAt!: Date | null;
  @ApiProperty({ nullable: true, type: Date }) lastLoginAt!: Date | null;
  @ApiProperty() activeLegs!: number;
  @ApiProperty({ description: 'Cash the partner collected and has not handed over yet, in paise.' }) cashHeldPaise!: number;
  @ApiProperty({ description: 'cashHeldPaise is above the soft cap (Settings). Always false when the cap is 0 (off).' }) overCap!: boolean;
}

export class SummaryQuery {
  @ApiPropertyOptional({ example: '2026-11-30', description: 'IST calendar date (YYYY-MM-DD). Default: today in IST.' })
  @IsOptional()
  @Matches(/^\d{4}-\d{2}-\d{2}$/, { message: 'date must be YYYY-MM-DD' })
  date?: string;
}

export const SUMMARY_LEGS = ['PICKUP', 'DELIVERY'] as const;
export type SummaryLeg = (typeof SUMMARY_LEGS)[number];

/** One finished job: a pickup this partner marked picked up, or a delivery they marked delivered. */
export class DriverSummaryJobDto {
  @ApiProperty() orderId!: string;
  @ApiProperty({ example: 'ID000123' }) orderNumber!: string;
  @ApiProperty({ enum: SUMMARY_LEGS }) leg!: SummaryLeg;
  /** When it was marked done (ISO instant). */
  @ApiProperty({ example: '2026-11-30T05:42:10.000Z' }) doneAt!: string;
  /** Cash this partner recorded at this delivery (0 for pickups and prepaid orders). */
  @ApiProperty() cashCollectedPaise!: number;
}

/** A partner's day (IST): jobs done and the cash to hand over at the shop. */
export class DriverSummaryDto {
  @ApiProperty({ example: '2026-11-30' }) date!: string;
  @ApiProperty() pickupsDone!: number;
  @ApiProperty() deliveriesDone!: number;
  @ApiProperty() cashCollectedPaise!: number;
  /** Oldest first. */
  @ApiProperty({ type: [DriverSummaryJobDto] }) jobs!: DriverSummaryJobDto[];
}

export class RouteQuery {
  @ApiPropertyOptional({ example: '2026-12-06', description: 'IST calendar date (YYYY-MM-DD). Default: today in IST.' })
  @IsOptional()
  @Matches(/^\d{4}-\d{2}-\d{2}$/, { message: 'date must be YYYY-MM-DD' })
  date?: string;
}

export const ROUTE_ORIGINS = ['PARTNER', 'HUB'] as const;
export type RouteOrigin = (typeof ROUTE_ORIGINS)[number];

/** One stop on the partner's day: a pickup or a delivery. */
export class RouteStopDto {
  /** 1, 2, 3 … in the order to visit; null for a stop already done. */
  @ApiProperty({ nullable: true, type: Number }) sequence!: number | null;
  @ApiProperty() orderId!: string;
  @ApiProperty({ example: 'ID000123' }) orderNumber!: string;
  @ApiProperty({ enum: SUMMARY_LEGS }) kind!: SummaryLeg;
  @ApiProperty({ enum: TimeSlot, enumName: 'TimeSlot' }) slot!: TimeSlot;
  @ApiProperty() slotLabel!: string;
  /** Locality and city ("Banjara Hills, Hyderabad"). */
  @ApiProperty() area!: string;
  /** The full address for a stop still to do; only the area once it is done. */
  @ApiProperty() address!: string;
  /** The map pin; null when the address has none (or the stop is done). */
  @ApiProperty({ nullable: true, type: Number }) latitude!: number | null;
  @ApiProperty({ nullable: true, type: Number }) longitude!: number | null;
  @ApiProperty({ enum: OrderStatus, enumName: 'OrderStatus' }) status!: OrderStatus;
  /** The partner finished this stop (picked up, or delivered). */
  @ApiProperty() done!: boolean;
}

/** GET /v1/driver/route: the partner's stops for a day, in the order to visit them. */
export class DriverRouteDto {
  @ApiProperty({ example: '2026-12-06' }) date!: string;
  /**
   * Where the order starts from: the partner's last known location (sent in the last 12 hours), else the shop's hub
   * from settings; null when neither is known (the first stop of each window is then the earliest booked).
   */
  @ApiProperty({ enum: ROUTE_ORIGINS, nullable: true, type: String }) origin!: RouteOrigin | null;
  /**
   * Stops to do first, by slot window and nearest next within a window; then stops without a map pin; then stops done.
   */
  @ApiProperty({ type: [RouteStopDto] }) stops!: RouteStopDto[];
}
