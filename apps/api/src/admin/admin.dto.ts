import { ApiProperty, ApiPropertyOptional, PartialType } from '@nestjs/swagger';
import { Transform } from 'class-transformer';
import {
  ArrayMaxSize,
  IsArray,
  IsBoolean,
  IsEmail,
  IsEnum,
  IsIn,
  IsInt,
  IsLatitude,
  IsLongitude,
  IsNumber,
  IsOptional,
  IsString,
  IsUUID,
  Length,
  Matches,
  Max,
  MaxLength,
  Min,
  ValidateIf,
} from 'class-validator';
import { PageQueryDto } from '../common/pagination.js';
import { blankToNull } from '../common/transforms.js';
import { DispatchMode, ReferralStatus, Role } from '../generated/prisma/enums.js';
import { UserDto } from '../users/user.dto.js';

export class CustomersQuery extends PageQueryDto {
  @ApiPropertyOptional({ description: 'Name or phone' })
  @IsOptional()
  @IsString()
  @MaxLength(60)
  search?: string;
}

export class CreateCustomerDto {
  @ApiProperty({ example: '9876543210' })
  @IsString()
  @Length(10, 16)
  phone!: string;

  @ApiProperty({ example: 'Priya Sharma' })
  @IsString()
  @Length(2, 80)
  name!: string;

  @ApiPropertyOptional({ nullable: true, type: String })
  @IsOptional()
  @Transform(blankToNull)
  @ValidateIf((_, v) => v !== null)
  @IsEmail()
  email?: string | null;
}

export class UpdateCustomerDto extends PartialType(CreateCustomerDto) {
  @ApiPropertyOptional()
  @IsOptional()
  @IsBoolean()
  isActive?: boolean;

  @ApiPropertyOptional({ description: 'A staff or test account: left out of Insights' })
  @IsOptional()
  @IsBoolean()
  isTest?: boolean;
}

/** The customer whose referral code brought this customer in. */
export class ReferredByDto {
  @ApiProperty() referralId!: string;
  @ApiProperty() referrerId!: string;
  @ApiProperty({ nullable: true, type: String }) referrerName!: string | null;
  @ApiProperty({ nullable: true, type: String }) referrerPhone!: string | null;
  @ApiProperty() code!: string;
  @ApiProperty({ enum: ReferralStatus, enumName: 'ReferralStatus' }) status!: ReferralStatus;
}

/** One customer, as the admin customer page shows them. */
export class CustomerDetailDto extends UserDto {
  @ApiProperty({ type: ReferredByDto, nullable: true }) referredBy!: ReferredByDto | null;
}

export class CustomerListItemDto extends UserDto {
  @ApiProperty() orderCount!: number;
  @ApiProperty({ nullable: true, type: Date }) lastOrderAt!: Date | null;
}

export class CustomerPageDto {
  @ApiProperty({ type: [CustomerListItemDto] }) items!: CustomerListItemDto[];
  @ApiProperty() page!: number;
  @ApiProperty() pageSize!: number;
  @ApiProperty() total!: number;
}

export class AuditQuery extends PageQueryDto {
  @ApiPropertyOptional() @IsOptional() @IsUUID() actorId?: string;
  @ApiPropertyOptional() @IsOptional() @IsString() @MaxLength(100) action?: string;
  @ApiPropertyOptional() @IsOptional() @Matches(/^\d{4}-\d{2}-\d{2}$/) from?: string;
  @ApiPropertyOptional() @IsOptional() @Matches(/^\d{4}-\d{2}-\d{2}$/) to?: string;
  @ApiPropertyOptional({ description: 'Only this kind of record, e.g. order, user, app_version' })
  @IsOptional()
  @IsString()
  @MaxLength(60)
  entity?: string;

  @ApiPropertyOptional({ description: 'Only this record, e.g. an order id' })
  @IsOptional()
  @IsString()
  @MaxLength(80)
  entityId?: string;
}

export class AuditEntryDto {
  @ApiProperty() id!: string;
  @ApiProperty() action!: string;
  @ApiProperty() entity!: string;
  @ApiProperty({ nullable: true, type: String }) entityId!: string | null;
  @ApiProperty({ nullable: true, type: String }) actorId!: string | null;
  @ApiProperty({ nullable: true, type: String }) actorName!: string | null;
  @ApiProperty({ type: Object, nullable: true }) data!: unknown;
  @ApiProperty() createdAt!: Date;
}

export class AuditPageDto {
  @ApiProperty({ type: [AuditEntryDto] }) items!: AuditEntryDto[];
  @ApiProperty() page!: number;
  @ApiProperty() pageSize!: number;
  @ApiProperty() total!: number;
}

export class CreateStaffDto {
  @ApiProperty({ example: '9876543210' })
  @IsString()
  @Length(10, 16)
  phone!: string;

  @ApiProperty()
  @IsString()
  @Length(2, 80)
  name!: string;

  @ApiProperty({ enum: [Role.ADMIN, Role.SUPER_ADMIN] })
  @IsIn([Role.ADMIN, Role.SUPER_ADMIN])
  role!: Role;
}

export class UpdateStaffDto {
  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @Length(2, 80)
  name?: string;

  @ApiPropertyOptional({ enum: [Role.ADMIN, Role.SUPER_ADMIN] })
  @IsOptional()
  @IsIn([Role.ADMIN, Role.SUPER_ADMIN])
  role?: Role;

  @ApiPropertyOptional()
  @IsOptional()
  @IsBoolean()
  isActive?: boolean;
}

export class UpdateSettingsDto {
  @ApiPropertyOptional({ description: 'Price-approval expiry, in hours.' }) @IsOptional() @IsInt() @Min(1) @Max(168) adjustmentExpiryHours?: number;
  @ApiPropertyOptional({ nullable: true, type: Number, description: 'Public first-response target; null keeps the promise off.' })
  @IsOptional() @ValidateIf((_, v) => v !== null) @IsInt() @Min(1) @Max(168) issueFirstResponseHours?: number | null;
  @ApiPropertyOptional() @IsOptional() @IsInt() @Min(0) minOrderPaise?: number;
  @ApiPropertyOptional({ description: 'The flat travel charge for a small order, in paise (0 = no charge).' }) @IsOptional() @IsInt() @Min(0) deliveryFeePaise?: number;
  @ApiPropertyOptional({ nullable: true, type: Number, description: 'Travel is free when the items total, before any coupon, reaches this many paise. Null = the charge always applies.' })
  @IsOptional()
  @ValidateIf((_, v) => v !== null)
  @IsInt()
  @Min(0)
  freeDeliveryAbovePaise?: number | null;
  @ApiPropertyOptional() @IsOptional() @IsInt() @Min(1) minTurnaroundHours?: number;
  @ApiPropertyOptional() @IsOptional() @IsInt() @Min(0) bookingCutoffMinutes?: number;
  @ApiPropertyOptional() @IsOptional() @IsInt() @Min(1) maxAdvanceDays?: number;
  @ApiPropertyOptional() @IsOptional() @IsInt() @Min(0) dispatchLeadMinutes?: number;
  @ApiPropertyOptional() @IsOptional() @IsInt() @Min(1) dispatchBatchSize?: number;
  @ApiPropertyOptional() @IsOptional() @IsInt() @Min(5) offerTimeoutSeconds?: number;
  @ApiPropertyOptional() @IsOptional() @IsInt() @Min(1) dispatchRetryMinutes?: number;
  @ApiPropertyOptional() @IsOptional() @IsInt() @Min(1) driverMaxActiveLegs?: number;
  @ApiPropertyOptional() @IsOptional() @IsInt() @Min(1) driverLocationMaxAgeMinutes?: number;
  @ApiPropertyOptional({ nullable: true, type: String, description: 'Send null to clear' })
  @IsOptional()
  @Transform(blankToNull)
  @ValidateIf((_, v) => v !== null)
  @IsString()
  @MaxLength(20)
  supportPhone?: string | null;

  @ApiPropertyOptional({ nullable: true, type: String, description: 'Send null to clear' })
  @IsOptional()
  @Transform(blankToNull)
  @ValidateIf((_, v) => v !== null)
  @IsEmail()
  supportEmail?: string | null;

  @ApiPropertyOptional({ nullable: true, type: Number, description: 'Hub latitude. Set with longitude and radius, or clear all three with null.' })
  @IsOptional()
  @ValidateIf((_, v) => v !== null)
  @IsLatitude()
  serviceCenterLatitude?: number | null;

  @ApiPropertyOptional({ nullable: true, type: Number })
  @IsOptional()
  @ValidateIf((_, v) => v !== null)
  @IsLongitude()
  serviceCenterLongitude?: number | null;

  @ApiPropertyOptional({ nullable: true, type: Number, description: 'Kilometres from the hub; null serves any distance' })
  @IsOptional()
  @ValidateIf((_, v) => v !== null)
  @IsNumber({ maxDecimalPlaces: 1 })
  @Min(0.5)
  @Max(100)
  serviceRadiusKm?: number | null;

  @ApiPropertyOptional({ type: [String], description: 'Served 6-digit PIN codes; empty serves every PIN code', example: ['500034', '500033'] })
  @IsOptional()
  @IsArray()
  @ArrayMaxSize(1000)
  @Matches(/^[1-9]\d{5}$/, { each: true, message: 'each PIN code must have 6 digits' })
  servicePincodes?: string[];

  @ApiPropertyOptional({
    nullable: true,
    type: Number,
    description: 'Pickups one window (a pickup date and slot) can hold. Null means no limit.',
    example: 8,
  })
  @IsOptional()
  @ValidateIf((_, v) => v !== null)
  @IsInt()
  @Min(1)
  @Max(1000)
  pickupCapacityPerSlot?: number | null;

  @ApiPropertyOptional({ description: 'Offer Express (next-day) orders. Keep off until the app version with Express is in the stores.' })
  @IsOptional()
  @IsBoolean()
  expressEnabled?: boolean;

  @ApiPropertyOptional({ minimum: 1, maximum: 168, description: 'Hours from pickup to the earliest delivery of an Express order.' })
  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(168)
  expressTurnaroundHours?: number;

  @ApiPropertyOptional({ minimum: 0, maximum: 300, description: 'The Express charge, as a percent of the items subtotal before any coupon.' })
  @IsOptional()
  @IsInt()
  @Min(0)
  @Max(300)
  expressSurchargePercent?: number;

  @ApiPropertyOptional({ minimum: 0, description: 'The smallest Express charge, in paise.' })
  @IsOptional()
  @IsInt()
  @Min(0)
  @Max(10_000_000)
  expressMinFeePaise?: number;

  @ApiPropertyOptional({
    minimum: 0,
    maximum: 100_000_000,
    description: 'A partner holding more cash than this (in paise) is asked to hand it over at the shop. 0 turns it off. Default 500000 (₹5,000).',
  })
  @IsOptional()
  @IsInt()
  @Min(0)
  @Max(100_000_000)
  cashSoftCapPaise?: number;

  @ApiPropertyOptional({
    enum: DispatchMode,
    enumName: 'DispatchMode',
    description:
      'OFFERS: online partners get offers and accept. MANUAL: staff assign every pickup and delivery. SINGLE_PARTNER: every ' +
      'pickup (when placed) and delivery (when ready) goes straight to singlePartnerId. Staff can assign by hand in every mode.',
  })
  @IsOptional()
  @IsEnum(DispatchMode)
  dispatchMode?: DispatchMode;

  @ApiPropertyOptional({
    nullable: true,
    type: String,
    format: 'uuid',
    description: 'The partner for SINGLE_PARTNER mode: an active delivery partner (400 NOT_A_PARTNER otherwise). Null clears it.',
  })
  @IsOptional()
  @ValidateIf((_, v) => v !== null)
  @IsUUID()
  singlePartnerId?: string | null;

  @ApiPropertyOptional({ description: 'Email the team for every new order (needs the Resend key and sender on the server).' })
  @IsOptional()
  @IsBoolean()
  orderEmailEnabled?: boolean;

  @ApiPropertyOptional({
    type: [String],
    maxItems: 10,
    description: 'Who gets the new-order email: up to 10 addresses. Saved trimmed, lower-cased and without duplicates.',
    example: ['orders@example.com'],
  })
  @IsOptional()
  @Transform(({ value }) => normalizeEmails(value))
  @IsArray()
  @ArrayMaxSize(10, { message: 'Add at most 10 order email recipients' })
  @IsEmail({}, { each: true, message: 'Each order email recipient must be a valid email address' })
  orderEmailRecipients?: string[];

  @ApiPropertyOptional({
    maxLength: 120,
    description: 'Subject of the new-order email. Placeholders: {orderNumber} {total} {customerName} {area} {pickupSlot}.',
    example: 'New order {orderNumber} · {total}',
  })
  @IsOptional()
  @Transform(({ value }) => (typeof value === 'string' ? value.trim() : value))
  @IsString()
  @Length(1, 120, { message: 'The order email subject must be 1 to 120 characters' })
  orderEmailSubject?: string;
}

/** Trimmed, lower-cased, blank lines dropped, each address once. Anything that is not a list of strings is left for the validators. */
function normalizeEmails(value: unknown): unknown {
  if (!Array.isArray(value) || !value.every((v) => typeof v === 'string')) return value;
  return [...new Set((value as string[]).map((v) => v.trim().toLowerCase()).filter(Boolean))];
}

export class DashboardDto {
  @ApiProperty() openIssues!: number;
  @ApiProperty() overdueIssues!: number;
  @ApiProperty() pendingAdjustments!: number;
  @ApiProperty({ description: 'Alerts from the last 14 days that did not reach the person and nobody has followed up' })
  undeliveredAlerts!: number;
  @ApiProperty({ description: 'Count of orders per status' }) byStatus!: Record<string, number>;
  @ApiProperty() pickupsToday!: number;
  @ApiProperty() deliveriesToday!: number;
  @ApiProperty() ordersToday!: number;
  @ApiProperty() needsAttention!: number;
  @ApiProperty({ description: 'Orders where the customer is owed money back (cancelled after paying, or overpaid)' })
  refundsDue!: number;
  @ApiProperty() driversOnline!: number;
  @ApiProperty() collectedTodayPaise!: number;
  @ApiProperty() collectedLast7DaysPaise!: number;
  @ApiProperty() collectedLast30DaysPaise!: number;
  @ApiProperty({ description: 'Orders placed per IST day, last 14 days' })
  dailyOrders!: { date: string; orders: number; valuePaise: number }[];
}

export class BusinessSettingsDto {
  @ApiProperty() adjustmentExpiryHours!: number;
  @ApiProperty({ nullable: true, type: Number }) issueFirstResponseHours!: number | null;
  @ApiProperty() minOrderPaise!: number;
  @ApiProperty({ description: 'The flat travel charge for a small order, in paise.' }) deliveryFeePaise!: number;
  @ApiProperty({ nullable: true, type: Number, description: 'Travel is free from this items total (before any coupon), in paise. Null = never free.' }) freeDeliveryAbovePaise!: number | null;
  @ApiProperty() minTurnaroundHours!: number;
  @ApiProperty() bookingCutoffMinutes!: number;
  @ApiProperty() maxAdvanceDays!: number;
  @ApiProperty() dispatchLeadMinutes!: number;
  @ApiProperty() dispatchBatchSize!: number;
  @ApiProperty() offerTimeoutSeconds!: number;
  @ApiProperty() dispatchRetryMinutes!: number;
  @ApiProperty() driverMaxActiveLegs!: number;
  @ApiProperty() driverLocationMaxAgeMinutes!: number;
  @ApiProperty({ nullable: true, type: String }) supportPhone!: string | null;
  @ApiProperty({ nullable: true, type: String }) supportEmail!: string | null;
  @ApiProperty({ nullable: true, type: Number }) serviceCenterLatitude!: number | null;
  @ApiProperty({ nullable: true, type: Number }) serviceCenterLongitude!: number | null;
  @ApiProperty({ nullable: true, type: Number }) serviceRadiusKm!: number | null;
  @ApiProperty({ type: [String] }) servicePincodes!: string[];
  @ApiProperty({ nullable: true, type: Number, description: 'Pickups one window can hold; null means no limit.' }) pickupCapacityPerSlot!: number | null;
  @ApiProperty() expressEnabled!: boolean;
  @ApiProperty() expressTurnaroundHours!: number;
  @ApiProperty() expressSurchargePercent!: number;
  @ApiProperty({ description: 'The smallest Express charge, in paise.' }) expressMinFeePaise!: number;
  @ApiProperty({ description: 'Cash a partner may hold before being asked to hand it over, in paise. 0 = off.' }) cashSoftCapPaise!: number;
  @ApiProperty({ enum: DispatchMode, enumName: 'DispatchMode' }) dispatchMode!: DispatchMode;
  @ApiProperty({ nullable: true, type: String, format: 'uuid' }) singlePartnerId!: string | null;
  @ApiProperty() orderEmailEnabled!: boolean;
  @ApiProperty({ type: [String] }) orderEmailRecipients!: string[];
  @ApiProperty() orderEmailSubject!: string;
  @ApiProperty({ description: 'The server has the Resend key and sender. Order emails are not sent without them, whatever the settings say.' })
  orderEmailConfigured!: boolean;
  @ApiProperty() updatedAt!: Date;
}

export function toSettingsDto(
  s: Omit<BusinessSettingsDto, 'orderEmailConfigured'> & { id?: number; cashHandoverFrom?: Date | null },
  orderEmailConfigured: boolean,
): BusinessSettingsDto {
  // cashHandoverFrom is set once by a migration and never edited, so it is not part of the settings screen.
  const { id: _id, cashHandoverFrom: _from, ...rest } = s;
  return { ...rest, orderEmailConfigured };
}
