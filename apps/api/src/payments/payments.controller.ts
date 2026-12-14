import { Body, Controller, Get, Headers, HttpCode, Param, ParseUUIDPipe, Post, Req, UnauthorizedException } from '@nestjs/common';
import type { RawBodyRequest } from '@nestjs/common';
import { ApiBearerAuth, ApiExcludeEndpoint, ApiProperty, ApiPropertyOptional, ApiTags } from '@nestjs/swagger';
import { SkipThrottle } from '@nestjs/throttler';
import { Transform } from 'class-transformer';
import { IsInt, IsNotEmpty, IsOptional, IsString, Length, Matches, MaxLength, Min, MinLength } from 'class-validator';
import type { Request } from 'express';
import { AuditService } from '../audit/audit.service.js';
import { CurrentUser, Public, Roles } from '../auth/decorators.js';
import type { Payment, User } from '../generated/prisma/client.js';
import { PaymentProvider, PaymentRecordStatus, Role } from '../generated/prisma/enums.js';
import { PaymentsService } from './payments.service.js';

export class VerifyCheckoutDto {
  @ApiProperty() @IsString() @Length(5, 100) razorpayOrderId!: string;
  @ApiProperty() @IsString() @Length(5, 100) razorpayPaymentId!: string;
  @ApiProperty() @IsString() @Length(10, 200) razorpaySignature!: string;
}

class CheckoutPrefillDto {
  @ApiProperty({ nullable: true, type: String }) name!: string | null;
  @ApiProperty({ nullable: true, type: String }) contact!: string | null;
  @ApiProperty({ nullable: true, type: String }) email!: string | null;
}

/** Everything Razorpay Checkout needs on the device. */
export class CheckoutParamsDto {
  @ApiProperty() keyId!: string;
  @ApiProperty() razorpayOrderId!: string;
  @ApiProperty() amountPaise!: number;
  @ApiProperty({ enum: ['INR'] }) currency!: 'INR';
  @ApiProperty() orderNumber!: string;
  @ApiProperty({ type: CheckoutPrefillDto }) prefill!: CheckoutPrefillDto;
}

export class PaymentStatusDto {
  @ApiProperty() paymentStatus!: string;
}

export class RecordCashDto {
  @ApiProperty({ description: 'Amount received, in paise' })
  @IsInt()
  @Min(1)
  amountPaise!: number;
}

export class RecordAdminUpiDto {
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

export class RejectUpiDto {
  @ApiProperty({ minLength: 3, maxLength: 300, example: 'Nothing arrived in the shop account' })
  @Transform(({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value))
  @IsString()
  @IsNotEmpty()
  @MinLength(3)
  @MaxLength(300)
  reason!: string;
}

export class PaymentDto {
  @ApiProperty() id!: string;
  @ApiProperty({ enum: PaymentProvider, enumName: 'PaymentProvider' }) provider!: PaymentProvider;
  @ApiProperty({ enum: PaymentRecordStatus, enumName: 'PaymentRecordStatus' }) status!: PaymentRecordStatus;
  @ApiProperty() amountPaise!: number;
  @ApiPropertyOptional({ nullable: true, type: String }) razorpayPaymentId!: string | null;
  /** UPI_SHOP: the transaction reference the partner typed, if any. */
  @ApiPropertyOptional({ nullable: true, type: String }) reference?: string | null;
  /** UPI_SHOP: why staff rejected it. */
  @ApiPropertyOptional({ nullable: true, type: String }) rejectedReason?: string | null;
  @ApiProperty() createdAt!: Date;
}

function rawString(raw: unknown, key: string): string | null {
  if (typeof raw !== 'object' || raw === null || Array.isArray(raw)) return null;
  const value = (raw as Record<string, unknown>)[key];
  return typeof value === 'string' ? value : null;
}

const toDto = (p: Payment): PaymentDto => ({
  id: p.id,
  provider: p.provider,
  status: p.status,
  amountPaise: p.amountPaise,
  razorpayPaymentId: p.razorpayPaymentId,
  ...(p.provider === PaymentProvider.UPI_SHOP ? { reference: rawString(p.raw, 'reference'), rejectedReason: rawString(p.raw, 'rejectedReason') } : {}),
  createdAt: p.createdAt,
});

@ApiTags('payments')
@ApiBearerAuth()
@Roles(Role.CUSTOMER)
@Controller()
export class PaymentsController {
  constructor(private readonly payments: PaymentsService) {}

  /** Returns the parameters for Razorpay Checkout on the device. */
  @Post('orders/:id/payments/razorpay')
  createRazorpayOrder(@CurrentUser() user: User, @Param('id', ParseUUIDPipe) id: string): Promise<CheckoutParamsDto> {
    return this.payments.createRazorpayOrder(user, id);
  }

  @Post('payments/razorpay/verify')
  @HttpCode(200)
  verify(@CurrentUser() user: User, @Body() dto: VerifyCheckoutDto): Promise<PaymentStatusDto> {
    return this.payments.verifyCheckout(user, dto.razorpayOrderId, dto.razorpayPaymentId, dto.razorpaySignature);
  }
}

@ApiTags('webhooks')
@Public()
@SkipThrottle()
@Controller('webhooks')
export class WebhooksController {
  constructor(private readonly payments: PaymentsService) {}

  @ApiExcludeEndpoint()
  @Post('razorpay')
  @HttpCode(200)
  async razorpay(
    @Req() req: RawBodyRequest<Request>,
    @Headers('x-razorpay-signature') signature?: string,
  ): Promise<{ ok: true }> {
    if (!(await this.payments.handleWebhook(req.rawBody, signature))) {
      throw new UnauthorizedException('Invalid signature');
    }
    return { ok: true };
  }
}

@ApiTags('admin · payments')
@ApiBearerAuth()
@Roles(Role.ADMIN, Role.SUPER_ADMIN)
@Controller('admin/orders/:id/payments')
export class AdminPaymentsController {
  constructor(
    private readonly payments: PaymentsService,
    private readonly audit: AuditService,
  ) {}

  @Get()
  async list(@Param('id', ParseUUIDPipe) id: string): Promise<PaymentDto[]> {
    return (await this.payments.listForOrder(id)).map(toDto);
  }

  @Post('cash')
  @HttpCode(204)
  async recordCash(
    @CurrentUser() actor: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: RecordCashDto,
  ): Promise<void> {
    await this.payments.recordCash(id, dto.amountPaise, actor);
    this.audit.log(actor.id, 'payment.cash_recorded', 'order', id, dto);
  }

  /**
   * Records a UPI payment received by staff outside the delivery flow, immediately captured for the full amount still due
   * (409 NOTHING_DUE when nothing is due).
   */
  @Post('upi')
  @HttpCode(201)
  async recordUpi(
    @CurrentUser() actor: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: RecordAdminUpiDto,
  ): Promise<PaymentDto> {
    const payment = await this.payments.recordAdminUpi(id, actor, dto.reference);
    this.audit.log(actor.id, 'payment.upi_recorded', 'order', id, {
      paymentId: payment.id,
      amountPaise: payment.amountPaise,
      ...(dto.reference ? { reference: dto.reference } : {}),
    });
    return toDto(payment);
  }
}

@ApiTags('admin · payments')
@ApiBearerAuth()
@Roles(Role.ADMIN, Role.SUPER_ADMIN)
@Controller('admin/payments')
export class AdminUpiPaymentsController {
  constructor(
    private readonly payments: PaymentsService,
    private readonly audit: AuditService,
  ) {}

  /** The money arrived in the shop's UPI: captures the payment, updates what the order has paid and sends the receipt. 409 ALREADY_DECIDED when done before. */
  @Post(':id/confirm-upi')
  @HttpCode(200)
  async confirm(@CurrentUser() actor: User, @Param('id', ParseUUIDPipe) id: string): Promise<PaymentDto> {
    const payment = await this.payments.confirmUpiShop(id, actor);
    this.audit.log(actor.id, 'payment.upi_shop_confirmed', 'order', payment.orderId, { paymentId: id, amountPaise: payment.amountPaise });
    return toDto(payment);
  }

  /** The money did not arrive: the pending payment is marked failed with the reason and the order stays in dues. 409 ALREADY_DECIDED when done before. */
  @Post(':id/reject-upi')
  @HttpCode(200)
  async reject(@CurrentUser() actor: User, @Param('id', ParseUUIDPipe) id: string, @Body() dto: RejectUpiDto): Promise<PaymentDto> {
    const payment = await this.payments.rejectUpiShop(id, dto.reason, actor);
    this.audit.log(actor.id, 'payment.upi_shop_rejected', 'order', payment.orderId, { paymentId: id, amountPaise: payment.amountPaise, reason: dto.reason });
    return toDto(payment);
  }
}
