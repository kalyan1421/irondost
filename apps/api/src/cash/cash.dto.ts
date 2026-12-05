import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsEnum, IsIn, IsInt, IsOptional, IsString, IsUUID, Matches, Max, MaxLength, Min } from 'class-validator';
import { PageQueryDto } from '../common/pagination.js';
import { fromDbDate } from '../common/time.js';
import { customerPhone } from '../common/phone.js';
import type { CashHandover, Payment, User } from '../generated/prisma/client.js';
import { CashHandoverMethod, CashHandoverStatus } from '../generated/prisma/enums.js';
import { PersonRefDto, StaffRefDto } from '../orders/order.dto.js';

/** The most one handover can be counted at: ₹10 lakh, far above a day's cash. */
const MAX_PAISE = 100_000_000;

/** One cash payment a partner recorded at a delivery. */
export class CashCollectionDto {
  @ApiProperty() paymentId!: string;
  @ApiProperty() orderId!: string;
  @ApiProperty({ example: 'ID000123' }) orderNumber!: string;
  @ApiProperty() amountPaise!: number;
  /** When the partner recorded it (marked delivered with cash). */
  @ApiProperty() collectedAt!: Date;
}

export class CashHandoverDto {
  @ApiProperty() id!: string;
  /** The partner who handed it over. */
  @ApiProperty({ type: PersonRefDto }) driver!: PersonRefDto;
  /** IST calendar day it was handed over (YYYY-MM-DD). */
  @ApiProperty({ example: '2026-12-06' }) businessDate!: string;
  /** The sum of the cash payments it covers. */
  @ApiProperty() amountPaise!: number;
  @ApiProperty({ enum: CashHandoverStatus, enumName: 'CashHandoverStatus' }) status!: CashHandoverStatus;
  /** How the partner gave the money to the shop: the cash itself, or a UPI transfer of the same amount. */
  @ApiProperty({ enum: CashHandoverMethod, enumName: 'CashHandoverMethod' }) method!: CashHandoverMethod;
  /** What staff counted. Null while PENDING. */
  @ApiProperty({ nullable: true, type: Number }) receivedAmountPaise!: number | null;
  @ApiProperty({ nullable: true, type: Date }) receivedAt!: Date | null;
  /** Staff member who counted it. Admin view only. */
  @ApiPropertyOptional({ type: StaffRefDto, nullable: true }) receivedBy?: StaffRefDto | null;
  /** Staff note on receiving or disputing it. */
  @ApiProperty({ nullable: true, type: String }) note!: string | null;
  @ApiProperty() createdAt!: Date;
  /** The cash payments it covers, oldest first. */
  @ApiProperty({ type: [CashCollectionDto] }) collections!: CashCollectionDto[];
}

/** GET /v1/driver/cash: the cash the partner holds, and their recent handovers. */
export class DriverCashDto {
  /** Cash collected and not yet handed over (since handovers started). */
  @ApiProperty() cashWithYouPaise!: number;
  /** The cash soft cap from Settings, in paise. 0 = no cap. */
  @ApiProperty() softCapPaise!: number;
  /** cashWithYouPaise is above the soft cap: hand it over at the shop. A warning only; nothing is blocked. */
  @ApiProperty() overCap!: boolean;
  /** The payments that make it up, oldest first. */
  @ApiProperty({ type: [CashCollectionDto] }) collections!: CashCollectionDto[];
  /** Handovers waiting for the shop to count them, oldest first. */
  @ApiProperty({ type: [CashHandoverDto] }) pending!: CashHandoverDto[];
  /** The latest handover the shop received or disputed in the last 7 days, if any. */
  @ApiProperty({ type: CashHandoverDto, nullable: true }) lastDecided!: CashHandoverDto | null;
}

export class CreateCashHandoverDto {
  @ApiProperty({
    description: 'The amount the partner saw and confirmed. If it no longer matches the cash with them: 409 CASH_CHANGED.',
    example: 16350,
  })
  @IsInt()
  @Min(1)
  @Max(MAX_PAISE)
  amountPaise!: number;

  @ApiPropertyOptional({
    enum: CashHandoverMethod,
    enumName: 'CashHandoverMethod',
    default: CashHandoverMethod.CASH,
    description: 'CASH: the notes and coins were handed to the shop. UPI: the same amount was sent to the shop by UPI.',
  })
  @IsOptional()
  @IsEnum(CashHandoverMethod)
  method?: CashHandoverMethod;
}

export class ReceiveCashHandoverDto {
  @ApiProperty({ description: 'What staff counted. The handover amount marks it RECEIVED; any other amount DISPUTED.', example: 16350 })
  @IsInt()
  @Min(0)
  @Max(MAX_PAISE)
  receivedAmountPaise!: number;

  @ApiPropertyOptional({ maxLength: 300 })
  @IsOptional()
  @IsString()
  @MaxLength(300)
  note?: string;
}

export const HANDOVER_FILTERS = ['PENDING', 'RECEIVED', 'DISPUTED', 'DECIDED'] as const;
export type HandoverFilter = (typeof HANDOVER_FILTERS)[number];

export class CashHandoverQuery extends PageQueryDto {
  @ApiPropertyOptional({ enum: HANDOVER_FILTERS, description: 'DECIDED = RECEIVED or DISPUTED. Default: all, pending first.' })
  @IsOptional()
  @IsIn(HANDOVER_FILTERS)
  status?: HandoverFilter;

  @ApiPropertyOptional()
  @IsOptional()
  @IsUUID()
  driverId?: string;

  @ApiPropertyOptional({ example: '2026-12-01', description: 'First business date (IST, YYYY-MM-DD)' })
  @IsOptional()
  @Matches(/^\d{4}-\d{2}-\d{2}$/, { message: 'from must be YYYY-MM-DD' })
  from?: string;

  @ApiPropertyOptional({ example: '2026-12-31', description: 'Last business date (IST, YYYY-MM-DD)' })
  @IsOptional()
  @Matches(/^\d{4}-\d{2}-\d{2}$/, { message: 'to must be YYYY-MM-DD' })
  to?: string;
}

export class CashHandoverPageDto {
  @ApiProperty({ type: [CashHandoverDto] }) items!: CashHandoverDto[];
  @ApiProperty() page!: number;
  @ApiProperty() pageSize!: number;
  @ApiProperty() total!: number;
  /** All PENDING handovers' amounts added up, whatever the filters. */
  @ApiProperty() pendingPaise!: number;
}

type PersonRow = Pick<User, 'id' | 'name' | 'phone' | 'contactPhone'>;
export type CollectionRow = Pick<Payment, 'id' | 'orderId' | 'amountPaise' | 'capturedAt' | 'createdAt'> & { order: { orderNumber: string } };
export type HandoverRow = CashHandover & {
  driver: PersonRow;
  receivedBy?: { id: string; name: string | null } | null;
  payments: CollectionRow[];
};

export function toCollectionDto(p: CollectionRow): CashCollectionDto {
  return {
    paymentId: p.id,
    orderId: p.orderId,
    orderNumber: p.order.orderNumber,
    amountPaise: p.amountPaise,
    collectedAt: p.capturedAt ?? p.createdAt,
  };
}

export function toHandoverDto(h: HandoverRow, viewer: 'ADMIN' | 'DRIVER'): CashHandoverDto {
  return {
    id: h.id,
    driver: { id: h.driver.id, name: h.driver.name, phone: customerPhone(h.driver) },
    businessDate: fromDbDate(h.businessDate),
    amountPaise: h.amountPaise,
    status: h.status,
    method: h.method,
    receivedAmountPaise: h.receivedAmountPaise,
    receivedAt: h.receivedAt,
    ...(viewer === 'ADMIN' ? { receivedBy: h.receivedBy ? { id: h.receivedBy.id, name: h.receivedBy.name } : null } : {}),
    note: h.note,
    createdAt: h.createdAt,
    collections: h.payments.map(toCollectionDto),
  };
}
