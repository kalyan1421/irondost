import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Transform, Type } from 'class-transformer';
import { ArrayMaxSize, IsArray, IsBoolean, IsInt, IsNotEmpty, IsOptional, IsString, Matches, MaxLength, Min, MinLength } from 'class-validator';
import { PageQueryDto } from '../common/pagination.js';
import { DELIVERY_CODE_PATTERN } from '../orders/delivery-code.js';
import { DELIVERY_PHOTOS_PER_ORDER } from '../orders/delivery-photos.js';
import { MIX_BUCKETS } from './dues-rules.js';

/** One delivered order the customer still owes money for. */
export class CustomerDueDto {
  @ApiProperty() orderId!: string;
  @ApiProperty({ example: 'ID000123' }) orderNumber!: string;
  @ApiProperty({ description: 'Money still due, in paise.' }) duePaise!: number;
  @ApiProperty() deliveredAt!: Date;
  /** Always false here: waived orders are left out of the customer's list. */
  @ApiProperty() waived!: boolean;
}

/** GET /v1/me/dues */
export class CustomerDuesDto {
  @ApiProperty({ type: [CustomerDueDto], description: 'Oldest first. Waived orders are not listed.' }) items!: CustomerDueDto[];
  @ApiProperty() totalDuePaise!: number;
}

export class DuesCustomerDto {
  @ApiProperty() id!: string;
  @ApiProperty({ nullable: true, type: String }) name!: string | null;
  @ApiProperty({ nullable: true, type: String }) phone!: string | null;
}

export class AdminDueDto {
  @ApiProperty() orderId!: string;
  @ApiProperty({ example: 'ID000123' }) orderNumber!: string;
  @ApiProperty({ type: DuesCustomerDto }) customer!: DuesCustomerDto;
  @ApiProperty({ description: 'Money still due, in paise.' }) duePaise!: number;
  @ApiProperty() deliveredAt!: Date;
  @ApiProperty({ description: 'Whole days since delivery (0 on the day).' }) daysOverdue!: number;
  @ApiProperty({ nullable: true, type: Date, description: 'When the 24 h reminder went out.' }) remindedAt24!: Date | null;
  @ApiProperty({ nullable: true, type: Date, description: 'When the 72 h reminder went out.' }) remindedAt72!: Date | null;
  @ApiProperty({ description: 'Staff waived it. Only listed with includeWaived=true, and never counted in totalDuePaise.' }) waived!: boolean;
  @ApiProperty({ description: 'A partner recorded a UPI payment to the shop QR that staff have not confirmed yet.' }) pendingUpi!: boolean;
  @ApiProperty({ nullable: true, type: String, format: 'uuid', description: 'The pending UPI payment to confirm or reject (POST /v1/admin/payments/:id/confirm-upi).' })
  pendingUpiPaymentId!: string | null;
}

export class AdminDuesPageDto {
  @ApiProperty({ type: [AdminDueDto], description: 'Oldest delivery first.' }) items!: AdminDueDto[];
  @ApiProperty() page!: number;
  @ApiProperty() pageSize!: number;
  @ApiProperty({ description: 'Orders matching the filters.' }) total!: number;
  @ApiProperty({ description: 'Money due on the orders matching the filters (waived ones excluded), in paise.' }) totalDuePaise!: number;
}

export class AdminDuesQuery extends PageQueryDto {
  @ApiPropertyOptional({ minimum: 0, description: 'Only orders delivered at least this many days ago.' })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(0)
  minDaysOverdue?: number;

  @ApiPropertyOptional({ description: 'Customer name or phone (part of it).' })
  @IsOptional()
  @Transform(({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value))
  @IsString()
  @MaxLength(60)
  customer?: string;

  @ApiPropertyOptional({ description: 'Also list orders whose dues were waived (flagged waived: true, not counted in totalDuePaise).' })
  @IsOptional()
  @Transform(({ value }) => value === true || value === 'true')
  @IsBoolean()
  includeWaived?: boolean;
}

export class DuesSummaryDto {
  @ApiProperty({ description: 'All money due on delivered orders, waived ones excluded, in paise.' }) totalDuePaise!: number;
  @ApiProperty({ description: 'Orders in dues.' }) count!: number;
  @ApiProperty({ description: 'Whole days since the oldest one was delivered; 0 when there are none.' }) oldestDays!: number;
}

export class PaymentMixQuery {
  @ApiPropertyOptional({ example: '2026-12-01', description: 'First day (IST, YYYY-MM-DD). Default: 30 days before `to`.' })
  @IsOptional()
  @Matches(/^\d{4}-\d{2}-\d{2}$/, { message: 'from must be YYYY-MM-DD' })
  from?: string;

  @ApiPropertyOptional({ example: '2026-12-31', description: 'Last day (IST, YYYY-MM-DD, inclusive). Default: today.' })
  @IsOptional()
  @Matches(/^\d{4}-\d{2}-\d{2}$/, { message: 'to must be YYYY-MM-DD' })
  to?: string;
}

export class PaymentMixRowDto {
  @ApiProperty({ enum: MIX_BUCKETS, enumName: 'PaymentMixBucket' }) bucket!: (typeof MIX_BUCKETS)[number];
  @ApiProperty() count!: number;
  @ApiProperty() amountPaise!: number;
}

/** GET /v1/admin/payments/mix */
export class PaymentMixDto {
  @ApiProperty({ example: '2026-12-01' }) from!: string;
  @ApiProperty({ example: '2026-12-31' }) to!: string;
  @ApiProperty({ type: [PaymentMixRowDto], description: 'Always all five buckets, in a fixed order.' }) buckets!: PaymentMixRowDto[];
  @ApiProperty({
    nullable: true,
    type: Number,
    description: 'Average days from delivery to the money arriving, for orders paid after delivery in the period. Null when there are none.',
  })
  avgDaysToCollect!: number | null;
}

const trim = ({ value }: { value: unknown }): unknown => (typeof value === 'string' ? value.trim() : value);

/** POST /v1/admin/orders/:id/dues/waive */
export class WaiveDuesDto {
  @ApiProperty({ minLength: 3, maxLength: 300, example: 'Regular customer, shop paid by phone call', description: 'Why the money still due is let go. Kept on the order, its history and the audit log.' })
  @Transform(trim)
  @IsString()
  @IsNotEmpty()
  @MinLength(3)
  @MaxLength(300)
  reason!: string;
}

/** POST /v1/admin/orders/:id/deliver-with-dues */
export class DeliverWithDuesDto {
  @ApiProperty({ minLength: 3, maxLength: 300, example: 'Customer will pay at the shop on Friday', description: 'Why it is delivered with money still due. Kept on the order, its history and the audit log.' })
  @Transform(trim)
  @IsString()
  @IsNotEmpty()
  @MinLength(3)
  @MaxLength(300)
  reason!: string;

  @ApiPropertyOptional({ example: '4821', description: "The customer's 4-digit delivery code. Without it, `withoutCodeReason` is required (as for any delivery by staff)." })
  @IsOptional()
  @Matches(DELIVERY_CODE_PATTERN, { message: 'code must be exactly 4 digits' })
  code?: string;

  @ApiPropertyOptional({ minLength: 3, maxLength: 300, description: 'With no code: why it is delivered without it (kept on the order and in the audit log).' })
  @IsOptional()
  @Transform(trim)
  @IsString()
  @MinLength(3)
  @MaxLength(300)
  withoutCodeReason?: string;

  @ApiPropertyOptional({
    type: [String],
    maxItems: DELIVERY_PHOTOS_PER_ORDER,
    description:
      '0 to 3 handover photo keys from POST /v1/admin/uploads/delivery-photos, uploaded by this staff member in the last ' +
      '12 hours and not on another order (as on the ordinary delivery).',
  })
  @IsOptional()
  @IsArray()
  @ArrayMaxSize(DELIVERY_PHOTOS_PER_ORDER)
  @IsString({ each: true })
  @MaxLength(200, { each: true })
  photoKeys?: string[];
}
