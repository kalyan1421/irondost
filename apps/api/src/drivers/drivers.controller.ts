import { Body, Controller, Get, HttpCode, Param, ParseUUIDPipe, Patch, Post, Put, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { AuditService } from '../audit/audit.service.js';
import { CurrentUser, Roles } from '../auth/decorators.js';
import { AppError } from '../common/errors.js';
import { DispatchService } from '../dispatch/dispatch.service.js';
import type { User } from '../generated/prisma/client.js';
import { OrderStatus, Role } from '../generated/prisma/enums.js';
import { canAddPickupPhotos, pickupPieceCount } from '../orders/intake.js';
import { ItemEditPreviewDto, OrderDto, PickupPhotosDto, toOrderDto, UpdateItemsDto } from '../orders/order.dto.js';
import { actorFor, OrdersService } from '../orders/orders.service.js';
import { toUserDto, UserDto } from '../users/user.dto.js';
import {
  AssignDto,
  CreateDriverDto,
  DeliverDto,
  DriverListItemDto,
  DriverRouteDto,
  DriverSummaryDto,
  LocationDto,
  OfferDto,
  RouteQuery,
  SetOnlineDto,
  SummaryQuery,
  TasksQuery,
  toOfferDto,
  UnassignDto,
  UpdateDriverDto,
} from './driver.dto.js';
import { DriversService } from './drivers.service.js';

@ApiTags('driver')
@ApiBearerAuth()
@Roles(Role.DRIVER)
@Controller('driver')
export class DriverController {
  constructor(
    private readonly drivers: DriversService,
    private readonly dispatch: DispatchService,
    private readonly orders: OrdersService,
  ) {}

  @Put('online')
  @HttpCode(204)
  setOnline(@CurrentUser() user: User, @Body() dto: SetOnlineDto): Promise<void> {
    return this.drivers.setOnline(user, dto.isOnline);
  }

  /** Send every 30–60 s while online. Drivers without a recent location get no offers. */
  @Put('location')
  @HttpCode(204)
  location(@CurrentUser() user: User, @Body() dto: LocationDto): Promise<void> {
    return this.drivers.updateLocation(user, dto.latitude, dto.longitude);
  }

  @Get('offers')
  async offers(@CurrentUser() user: User): Promise<OfferDto[]> {
    return (await this.dispatch.listOffers(user.id)).map(toOfferDto);
  }

  @Post('offers/:id/accept')
  @HttpCode(200)
  async accept(@CurrentUser() user: User, @Param('id', ParseUUIDPipe) id: string): Promise<OrderDto> {
    return toOrderDto((await this.dispatch.respond(user, id, true))!, 'DRIVER', new Date(), { driverId: user.id });
  }

  @Post('offers/:id/reject')
  @HttpCode(204)
  async reject(@CurrentUser() user: User, @Param('id', ParseUUIDPipe) id: string): Promise<void> {
    await this.dispatch.respond(user, id, false);
  }

  @Get('tasks')
  async tasks(@CurrentUser() user: User, @Query() q: TasksQuery): Promise<OrderDto[]> {
    return (await this.drivers.tasks(user.id, q.scope)).map((o) => toOrderDto(o, 'DRIVER', new Date(), { driverId: user.id }));
  }

  /** The partner's day (IST, default today): pickups and deliveries done, and the cash to hand over. */
  @Get('summary')
  summary(@CurrentUser() user: User, @Query() q: SummaryQuery): Promise<DriverSummaryDto> {
    return this.drivers.summary(user.id, q.date);
  }

  /**
   * The partner's pickups and deliveries for a day (IST, default today) in the order to visit them: by slot window, then
   * nearest next from their last known location or the hub. No routing service: straight-line distances only.
   */
  @Get('route')
  route(@CurrentUser() user: User, @Query() q: RouteQuery): Promise<DriverRouteDto> {
    return this.drivers.route(user.id, q.date);
  }

  @Get('orders/:id')
  async order(@CurrentUser() user: User, @Param('id', ParseUUIDPipe) id: string): Promise<OrderDto> {
    return toOrderDto(await this.drivers.orderFor(user.id, id), 'DRIVER', new Date(), { driverId: user.id });
  }

  /**
   * The total the changed items would make, without saving (the same rules as saving). For the live total while the
   * partner edits at the door; requiresApproval says the customer must OK it.
   */
  @Post('orders/:id/items/quote')
  @HttpCode(200)
  async quoteItems(
    @CurrentUser() user: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateItemsDto,
  ): Promise<ItemEditPreviewDto> {
    await this.pickupItemsOrder(user, id);
    return this.orders.previewItems(id, dto.items, dto.expectedRevision);
  }

  /**
   * Correct the items at the doorstep before confirming pickup. A lower or equal total applies at once; a higher one waits
   * for the customer's OK in the customer app (the order's PENDING_CUSTOMER adjustment) before Picked up is allowed.
   */
  @Put('orders/:id/items')
  async updateItems(
    @CurrentUser() user: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateItemsDto,
  ): Promise<OrderDto> {
    await this.pickupItemsOrder(user, id);
    const updated = await this.orders.updateItems(id, dto.items, actorFor(user, 'DRIVER'), dto.note, dto.expectedRevision);
    return toOrderDto(updated, 'DRIVER', new Date(), { driverId: user.id });
  }

  /**
   * Photos of the clothes at the door (1 to 5, keys from POST /v1/driver/uploads/pickup-photos) and an optional note.
   * Only the order's pickup partner, only while it is PICKUP_ASSIGNED (else 409 PHOTOS_LOCKED). They are saved as the
   * order's intake (count = the booked pieces), so the customer and staff see them. Saving again replaces them.
   */
  @Put('orders/:id/pickup-photos')
  async pickupPhotos(
    @CurrentUser() user: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: PickupPhotosDto,
  ): Promise<OrderDto> {
    const order = await this.drivers.orderFor(user.id, id);
    if (!canAddPickupPhotos(order, user.id)) {
      throw AppError.conflict('PHOTOS_LOCKED', 'Photos can only be added at pickup');
    }
    await this.orders.recordIntake(id, { count: pickupPieceCount(order.items), note: dto.note, photoKeys: dto.photoKeys }, user);
    return toOrderDto(await this.drivers.orderFor(user.id, id), 'DRIVER', new Date(), { driverId: user.id });
  }

  /** Needs at least one pickup photo (409 PICKUP_PHOTOS_REQUIRED) and no price request waiting (409 APPROVAL_PENDING). */
  @Post('orders/:id/picked-up')
  @HttpCode(200)
  async pickedUp(@CurrentUser() user: User, @Param('id', ParseUUIDPipe) id: string): Promise<OrderDto> {
    return toOrderDto(await this.drivers.markPickedUp(user, id), 'DRIVER', new Date(), { driverId: user.id });
  }

  /**
   * Dropped at the workshop: PICKED_UP → PROCESSING, as staff do with "received at workshop". Only the order's pickup
   * partner, and only while it is PICKED_UP; otherwise 409 NOT_ALLOWED.
   */
  @Post('orders/:id/at-workshop')
  @HttpCode(200)
  async atWorkshop(@CurrentUser() user: User, @Param('id', ParseUUIDPipe) id: string): Promise<OrderDto> {
    return toOrderDto(await this.drivers.markAtWorkshop(user, id), 'DRIVER', new Date(), { driverId: user.id });
  }

  @Post('orders/:id/out-for-delivery')
  @HttpCode(200)
  async outForDelivery(@CurrentUser() user: User, @Param('id', ParseUUIDPipe) id: string): Promise<OrderDto> {
    return toOrderDto(await this.drivers.startDelivery(user, id), 'DRIVER', new Date(), { driverId: user.id });
  }

  /**
   * Delivered, with the customer's 4-digit code. Wrong code: 422 DELIVERY_CODE_WRONG (details.attemptsLeft). After 5 wrong
   * codes: 423 DELIVERY_CODE_LOCKED until staff finish it in admin. Money still due needs collectedCash: true (400 PAYMENT_DUE).
   * At least one handover photo is required (photoKeys; 400 DELIVERY_PHOTO_REQUIRED, or 400 INVALID_PHOTO for a key that is
   * not this partner's fresh, unused upload).
   */
  @Post('orders/:id/delivered')
  @HttpCode(200)
  async delivered(
    @CurrentUser() user: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: DeliverDto,
  ): Promise<OrderDto> {
    const order = await this.drivers.markDelivered(user, id, dto.code, dto.collectedCash ?? false, dto.note, dto.photoKeys);
    return toOrderDto(order, 'DRIVER', new Date(), { driverId: user.id });
  }

  /** Items change only at the door: the order's pickup partner, while it is PICKUP_ASSIGNED (else 409 ITEMS_LOCKED). */
  private async pickupItemsOrder(user: User, id: string) {
    const order = await this.drivers.orderFor(user.id, id);
    if (order.pickupDriverId !== user.id || order.status !== OrderStatus.PICKUP_ASSIGNED) {
      throw AppError.conflict('ITEMS_LOCKED', 'Items can only be changed at pickup');
    }
    return order;
  }
}

@ApiTags('admin · drivers')
@ApiBearerAuth()
@Roles(Role.ADMIN, Role.SUPER_ADMIN)
@Controller('admin')
export class AdminDriversController {
  constructor(
    private readonly drivers: DriversService,
    private readonly dispatch: DispatchService,
    private readonly audit: AuditService,
  ) {}

  @Get('drivers')
  list(): Promise<DriverListItemDto[]> {
    return this.drivers.list();
  }

  /** A partner's day (IST, default today): the same shape as GET /v1/driver/summary. */
  @Get('drivers/:id/summary')
  async summary(@Param('id', ParseUUIDPipe) id: string, @Query() q: SummaryQuery): Promise<DriverSummaryDto> {
    await this.drivers.requireDriver(id);
    return this.drivers.summary(id, q.date);
  }

  @Post('drivers')
  async create(@CurrentUser() actor: User, @Body() dto: CreateDriverDto): Promise<UserDto> {
    const user = await this.drivers.create(dto);
    this.audit.log(actor.id, 'driver.created', 'user', user.id, { phone: user.phone, name: user.name });
    return toUserDto(user);
  }

  @Patch('drivers/:id')
  async update(
    @CurrentUser() actor: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateDriverDto,
  ): Promise<UserDto> {
    const user = await this.drivers.update(id, dto);
    this.audit.log(actor.id, 'driver.updated', 'user', id, dto);
    return toUserDto(user);
  }

  /** Assign (or reassign) a driver to the pickup or delivery leg of an order. */
  @Post('orders/:id/assign')
  @HttpCode(200)
  async assign(
    @CurrentUser() actor: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: AssignDto,
  ): Promise<OrderDto> {
    const order = await this.dispatch.assign(id, dto.leg, dto.driverId, actor);
    this.audit.log(actor.id, 'order.assigned', 'order', id, dto);
    return toOrderDto(order, 'ADMIN');
  }

  /** Remove the driver from a leg; automatic dispatch starts looking again. */
  @Post('orders/:id/unassign')
  @HttpCode(200)
  async unassign(
    @CurrentUser() actor: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UnassignDto,
  ): Promise<OrderDto> {
    const order = await this.dispatch.unassign(id, dto.leg, actor);
    this.audit.log(actor.id, 'order.unassigned', 'order', id, dto);
    return toOrderDto(order, 'ADMIN');
  }
}
