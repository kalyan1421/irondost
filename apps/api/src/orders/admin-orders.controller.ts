import { Body, Controller, Get, Headers, HttpCode, Param, ParseUUIDPipe, Post, Put, Query, Res } from '@nestjs/common';
import type { Response } from 'express';
import { EventEmitter2 } from '@nestjs/event-emitter';
import { ApiBearerAuth, ApiHeader, ApiTags } from '@nestjs/swagger';
import { AuditService } from '../audit/audit.service.js';
import { CurrentUser, Roles } from '../auth/decorators.js';
import { AppError } from '../common/errors.js';
import { Events, type PaymentCapturedEvent } from '../events.js';
import type { User } from '../generated/prisma/client.js';
import { OrderSource, OrderStatus, Role } from '../generated/prisma/enums.js';
import {
  AdminOrdersQuery,
  AdminPlaceOrderDto,
  ChangeStatusDto,
  OrderDto,
  OrderPageDto,
  QuoteDto,
  QuoteRequestDto,
  toOrderDto,
  UpdateItemsDto,
  ItemEditPreviewDto,
  RecordIntakeDto,
} from './order.dto.js';
import { DeliverWithDuesDto, WaiveDuesDto } from '../dues/dues.dto.js';
import { PaymentsService } from '../payments/payments.service.js';
import { attemptsLeft } from './delivery-code.js';
import { actorFor, orderRef, OrdersService } from './orders.service.js';

@ApiTags('admin · orders')
@ApiBearerAuth()
@Roles(Role.ADMIN, Role.SUPER_ADMIN)
@Controller('admin/orders')
export class AdminOrdersController {
  constructor(
    private readonly orders: OrdersService,
    private readonly audit: AuditService,
    private readonly payments: PaymentsService,
    private readonly events: EventEmitter2,
  ) {}

  @Get()
  async list(@Query() q: AdminOrdersQuery): Promise<OrderPageDto> {
    const page = await this.orders.adminList(q);
    return { ...page, items: page.items.map((o) => toOrderDto(o, 'ADMIN')) };
  }

  @Get(':id')
  async get(@Param('id', ParseUUIDPipe) id: string): Promise<OrderDto> {
    return toOrderDto(await this.orders.getById(id), 'ADMIN');
  }

  @Post('quote/:customerId')
  @HttpCode(200)
  quote(@Param('customerId', ParseUUIDPipe) customerId: string, @Body() dto: QuoteRequestDto): Promise<QuoteDto> {
    return this.orders.quote(customerId, dto.items, dto.promoCode, dto.referralCode, dto.express);
  }

  /** Place an order on a customer's behalf (phone orders). */
  @Post()
  @ApiHeader({ name: 'Idempotency-Key', required: false, description: 'Reuse the same key when retrying one phone-order draft.' })
  async place(@CurrentUser() actor: User, @Body() dto: AdminPlaceOrderDto,
    @Headers('idempotency-key') key: string | undefined, @Res({ passthrough: true }) res: Response): Promise<OrderDto> {
    if (key !== undefined && !/^[A-Za-z0-9_-]{8,100}$/.test(key)) {
      throw AppError.badRequest('INVALID_IDEMPOTENCY_KEY', 'Idempotency-Key must be 8–100 letters, digits, "-" or "_"');
    }
    const { order, replayed, ignoredDues } = await this.orders.place(dto.customerId, dto, OrderSource.ADMIN, actor, key ? `admin_${actor.id}_${key}` : undefined, {
      outsideAreaReason: dto.outsideAreaReason,
      capacityOverrideReason: dto.capacityOverrideReason,
      ignoreDues: dto.ignoreDues,
    });
    if (replayed) res.setHeader('Idempotent-Replayed', 'true');
    // The reasons are on the order only when they were needed, so the log shows exactly which rules staff went past.
    else {
      this.audit.log(actor.id, 'order.placed_for_customer', 'order', order.id, {
        orderNumber: order.orderNumber,
        ...(order.areaOverrideReason ? { outsideAreaReason: order.areaOverrideReason } : {}),
        ...(order.capacityOverrideReason ? { capacityOverrideReason: order.capacityOverrideReason } : {}),
        ...(ignoredDues
          ? {
              ignoreDues: true,
              oldestDueOrderNumber: ignoredDues.orderNumber,
              oldestDuePaise: ignoredDues.duePaise,
              ...(dto.ignoreDuesReason ? { ignoreDuesReason: dto.ignoreDuesReason } : {}),
            }
          : {}),
      });
    }
    return toOrderDto(order, 'ADMIN');
  }

  /** Move an order along its lifecycle. */
  @Post(':id/status')
  @HttpCode(200)
  async changeStatus(
    @CurrentUser() actor: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: ChangeStatusDto,
  ): Promise<OrderDto> {
    if (dto.status === OrderStatus.PICKUP_ASSIGNED || dto.status === OrderStatus.DELIVERY_ASSIGNED) {
      throw AppError.badRequest('USE_ASSIGN_ENDPOINT', 'Partner assignment is retired; move the order directly to PICKED_UP or OUT_FOR_DELIVERY');
    }
    if (dto.collectedCash && dto.collectedUpi) {
      throw AppError.badRequest('ONE_PAYMENT_ONLY', 'Send either collectedCash or collectedUpi, not both');
    }
    if (dto.collectedCash && dto.status !== OrderStatus.DELIVERED) {
      throw AppError.badRequest('CASH_ONLY_WITH_DELIVERY', 'collectedCash only applies when marking an order delivered');
    }
    if (dto.collectedUpi && dto.status !== OrderStatus.DELIVERED) {
      throw AppError.badRequest('UPI_ONLY_WITH_DELIVERY', 'collectedUpi only applies when marking an order delivered');
    }
    if (dto.keepTravelCharge && dto.status !== OrderStatus.CANCELLED) {
      throw AppError.badRequest('KEEP_ONLY_WITH_CANCEL', 'keepTravelCharge only applies when cancelling an order');
    }
    const delivering = dto.status === OrderStatus.DELIVERED;
    if ((dto.code !== undefined || dto.reason !== undefined) && !delivering) {
      throw AppError.badRequest('CODE_ONLY_WITH_DELIVERY', 'code and reason only apply when marking an order delivered');
    }
    if (dto.photoKeys !== undefined && !delivering) {
      throw AppError.badRequest('PHOTOS_ONLY_WITH_DELIVERY', 'photoKeys only apply when marking an order delivered');
    }
    // Staff deliver with the customer's code or, when the customer cannot give it, with a reason that stays on the order.
    // Both are checked inside the delivery (after the status rules), so a delivery that is not allowed yet still says so.
    const withoutCodeReason = delivering && dto.code === undefined ? (dto.reason?.trim() ?? '') : null;
    // Cash or UPI taken at the door is recorded in the same transaction as the delivery, as the partner app does.
    let cashPaise = 0;
    let cashPaymentId: string | null = null;
    let upiPaise = 0;
    let upiPaymentId: string | null = null;
    let attachedPhotos = 0;
    const order = await this.orders.transition(id, dto.status, actorFor(actor, 'ADMIN'), {
      note: withoutCodeReason ? [`Delivered without code: ${withoutCodeReason}`, dto.note?.trim()].filter(Boolean).join('. ') : dto.note,
      cancelReason: dto.status === OrderStatus.CANCELLED ? (dto.note ?? 'Cancelled by admin') : undefined,
      keepTravelCharge: dto.keepTravelCharge,
      deliveredWithoutCodeReason: withoutCodeReason ?? undefined,
      inTx:
        delivering
          ? async (tx, before) => {
              if (withoutCodeReason !== null && withoutCodeReason.length < 3) {
                throw AppError.badRequest('REASON_REQUIRED', "Enter the customer's delivery code, or say why it is delivered without it");
              }
              // A wrong code from staff is refused but not counted: staff can always deliver with a reason instead.
              if (dto.code !== undefined && before.deliveryCode !== dto.code) {
                throw AppError.unprocessable('DELIVERY_CODE_WRONG', 'That code is not right. Check it with the customer, or deliver without it and give a reason.', {
                  attemptsLeft: attemptsLeft(before.deliveryCodeAttempts),
                });
              }
              if (dto.photoKeys) {
                attachedPhotos = await this.orders.claimDeliveryPhotosInTx(tx, id, actor.id, dto.photoKeys);
              }
              if (dto.collectedCash) ({ amountPaise: cashPaise, paymentId: cashPaymentId } = await this.payments.recordCashInTx(tx, id, actor.id));
              if (dto.collectedUpi) {
                ({ amountPaise: upiPaise, paymentId: upiPaymentId } = await this.payments.recordUpiInTx(
                  tx,
                  id,
                  actor.id,
                  dto.collectedUpi.reference,
                ));
              }
            }
          : undefined,
    });
    if (cashPaise > 0) {
      this.events.emit(Events.PaymentCaptured, {
        ...orderRef(order),
        amountPaise: cashPaise,
        provider: 'CASH',
        ...(cashPaymentId ? { paymentId: cashPaymentId } : {}),
      } satisfies PaymentCapturedEvent);
    }
    if (upiPaise > 0) {
      this.events.emit(Events.PaymentCaptured, {
        ...orderRef(order),
        amountPaise: upiPaise,
        provider: 'UPI_SHOP',
        ...(upiPaymentId ? { paymentId: upiPaymentId } : {}),
      } satisfies PaymentCapturedEvent);
    }
    this.audit.log(actor.id, 'order.status_changed', 'order', id, {
      to: dto.status,
      note: dto.note,
      ...(cashPaise > 0 ? { cashCollectedPaise: cashPaise } : {}),
      ...(upiPaise > 0
        ? {
            upiCollectedPaise: upiPaise,
            ...(dto.collectedUpi?.reference ? { upiReference: dto.collectedUpi.reference } : {}),
          }
        : {}),
      ...(attachedPhotos > 0 ? { deliveryPhotos: attachedPhotos } : {}),
      ...(order.travelChargeKept ? { travelChargeKeptPaise: order.deliveryFeePaise } : {}),
      ...(delivering ? (withoutCodeReason ? { deliveredWithoutCode: true, reason: withoutCodeReason } : { deliveredWithCode: true }) : {}),
    });
    return toOrderDto(order, 'ADMIN');
  }

  /**
   * Let go of the money still due on a delivered order (a reason is required). It is no longer in dues and stops blocking the
   * customer. 409 NOT_IN_DUES when the order is not delivered, owes nothing, or is already waived.
   */
  @Post(':id/dues/waive')
  @HttpCode(200)
  async waiveDues(@CurrentUser() actor: User, @Param('id', ParseUUIDPipe) id: string, @Body() dto: WaiveDuesDto): Promise<OrderDto> {
    const { order, waivedPaise } = await this.orders.waiveDues(id, dto.reason, actor);
    this.audit.log(actor.id, 'order.dues_waived', 'order', id, { orderNumber: order.orderNumber, waivedPaise, reason: dto.reason });
    return toOrderDto(order, 'ADMIN');
  }

  /**
   * Mark the order delivered while money is still due, with a reason: it then shows in dues. The delivery code rules are
   * those of any delivery by staff (the code, or `withoutCodeReason`), and so are handover photos (`photoKeys`, 0 to 3).
   * 409 NOTHING_DUE when nothing is due.
   */
  @Post(':id/deliver-with-dues')
  @HttpCode(200)
  async deliverWithDues(@CurrentUser() actor: User, @Param('id', ParseUUIDPipe) id: string, @Body() dto: DeliverWithDuesDto): Promise<OrderDto> {
    const { order, duePaise, deliveryPhotos } = await this.orders.deliverWithDues(id, dto, actor);
    this.audit.log(actor.id, 'order.delivered_with_dues', 'order', id, {
      orderNumber: order.orderNumber,
      duePaise,
      reason: dto.reason,
      ...(deliveryPhotos > 0 ? { deliveryPhotos } : {}),
      ...(dto.code === undefined ? { deliveredWithoutCode: true, withoutCodeReason: dto.withoutCodeReason } : { deliveredWithCode: true }),
    });
    return toOrderDto(order, 'ADMIN');
  }

  @Put(':id/items')
  async updateItems(
    @CurrentUser() actor: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateItemsDto,
  ): Promise<OrderDto> {
    const order = await this.orders.updateItems(id, dto.items, actorFor(actor, 'ADMIN'), dto.note, dto.expectedRevision);
    this.audit.log(actor.id, 'order.items_updated', 'order', id, dto);
    return toOrderDto(order, 'ADMIN');
  }

  /**
   * Records what was counted at pickup: pieces, an optional note and up to 5 photos (keys from
   * POST /v1/admin/uploads/intake-photos). Allowed from PICKUP_ASSIGNED to PROCESSING; saving again replaces it.
   * The customer is told the first time.
   */
  @Put(':id/intake')
  async recordIntake(
    @CurrentUser() actor: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: RecordIntakeDto,
  ): Promise<OrderDto> {
    const order = await this.orders.recordIntake(id, dto, actor);
    this.audit.log(actor.id, 'order.intake_recorded', 'order', id, { count: dto.count, photos: dto.photoKeys.length });
    return toOrderDto(order, 'ADMIN');
  }

  @Post(':id/items/quote')
  @HttpCode(200)
  previewItems(@Param('id', ParseUUIDPipe) id: string, @Body() dto: UpdateItemsDto): Promise<ItemEditPreviewDto> {
    return this.orders.previewItems(id, dto.items, dto.expectedRevision);
  }
}
