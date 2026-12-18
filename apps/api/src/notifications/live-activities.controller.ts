import { Body, Controller, HttpCode, Param, ParseUUIDPipe, Put } from '@nestjs/common';
import { ApiBearerAuth, ApiProperty, ApiTags } from '@nestjs/swagger';
import { IsString, Length } from 'class-validator';
import { CurrentUser, Roles } from '../auth/decorators.js';
import { AppError } from '../common/errors.js';
import type { User } from '../generated/prisma/client.js';
import { Role } from '../generated/prisma/enums.js';
import { PrismaService } from '../prisma/prisma.service.js';
import { isFinalStatus } from './live-progress.js';

export class LiveActivityTokenDto {
  /** This phone's FCM token, as registered with POST /me/devices. */
  @ApiProperty()
  @IsString()
  @Length(10, 4096)
  fcmToken!: string;

  /** The Live Activity's own push token (hex), from ActivityKit. */
  @ApiProperty()
  @IsString()
  @Length(10, 1024)
  activityToken!: string;
}

@ApiTags('orders')
@ApiBearerAuth()
@Roles(Role.CUSTOMER)
@Controller('orders')
export class LiveActivitiesController {
  constructor(private readonly prisma: PrismaService) {}

  /**
   * The iPhone app started a Live Activity for this order (lock screen progress): status changes will update it until
   * the order is delivered or cancelled. Calling again with a new token replaces the old one. 409 ORDER_FINISHED once
   * the order has ended; 404 when the order or the phone is not the caller's.
   */
  @Put(':id/live-activity')
  @HttpCode(204)
  async register(
    @CurrentUser() user: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: LiveActivityTokenDto,
  ): Promise<void> {
    const [order, device] = await Promise.all([
      this.prisma.order.findFirst({ where: { id, customerId: user.id }, select: { status: true } }),
      this.prisma.device.findFirst({ where: { fcmToken: dto.fcmToken, userId: user.id }, select: { id: true } }),
    ]);
    if (!order) throw AppError.notFound('Order');
    if (!device) throw AppError.notFound('Device');
    if (isFinalStatus(order.status)) throw AppError.conflict('ORDER_FINISHED', 'This order has ended');
    await this.prisma.orderLiveActivity.upsert({
      where: { orderId_fcmToken: { orderId: id, fcmToken: dto.fcmToken } },
      create: { orderId: id, fcmToken: dto.fcmToken, activityToken: dto.activityToken },
      update: { activityToken: dto.activityToken },
    });
    // Delivered or cancelled while this was being saved: the final update has already gone out, so nothing would end
    // this row. Take it back out and tell the app.
    const now = await this.prisma.order.findUnique({ where: { id }, select: { status: true } });
    if (now && isFinalStatus(now.status)) {
      await this.prisma.orderLiveActivity.deleteMany({ where: { orderId: id, fcmToken: dto.fcmToken } });
      throw AppError.conflict('ORDER_FINISHED', 'This order has ended');
    }
  }
}
