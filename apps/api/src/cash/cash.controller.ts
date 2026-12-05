import { Body, Controller, Get, HttpCode, Module, Param, ParseUUIDPipe, Post, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { CurrentUser, Roles } from '../auth/decorators.js';
import type { User } from '../generated/prisma/client.js';
import { Role } from '../generated/prisma/enums.js';
import {
  CashHandoverDto,
  CashHandoverPageDto,
  CashHandoverQuery,
  CreateCashHandoverDto,
  DriverCashDto,
  ReceiveCashHandoverDto,
} from './cash.dto.js';
import { CashService } from './cash.service.js';

@ApiTags('driver')
@ApiBearerAuth()
@Roles(Role.DRIVER)
@Controller('driver/cash')
export class DriverCashController {
  constructor(private readonly cash: CashService) {}

  /** Cash collected at deliveries and not yet handed over, handovers waiting for the shop, and the last one decided. */
  @Get()
  mine(@CurrentUser() user: User): Promise<DriverCashDto> {
    return this.cash.forDriver(user.id);
  }

  /**
   * Hand all the cash with you to the shop: one PENDING handover of every cash payment not handed over yet. 409
   * NOTHING_TO_HAND_OVER when there is none, `method` says whether it was given as CASH (default) or sent by UPI, 409 CASH_CHANGED when amountPaise is no longer the cash with you.
   */
  @Post('handovers')
  @HttpCode(201)
  handOver(@CurrentUser() user: User, @Body() dto: CreateCashHandoverDto): Promise<CashHandoverDto> {
    return this.cash.handOver(user, dto.amountPaise, dto.method);
  }
}

@ApiTags('admin · cash')
@ApiBearerAuth()
@Roles(Role.ADMIN, Role.SUPER_ADMIN)
@Controller('admin/cash-handovers')
export class AdminCashController {
  constructor(private readonly cash: CashService) {}

  /** Partners' cash handovers, pending first then newest; filter by status, partner and business date. */
  @Get()
  list(@Query() q: CashHandoverQuery): Promise<CashHandoverPageDto> {
    return this.cash.list(q);
  }

  /**
   * The cash was counted. receivedAmountPaise equal to the handover marks it RECEIVED, any other amount DISPUTED (both
   * figures kept). The partner is told either way. 409 ALREADY_DECIDED when it was marked before.
   */
  @Post(':id/receive')
  @HttpCode(200)
  receive(
    @CurrentUser() actor: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: ReceiveCashHandoverDto,
  ): Promise<CashHandoverDto> {
    return this.cash.receive(id, actor, dto.receivedAmountPaise, dto.note);
  }
}

@Module({
  controllers: [DriverCashController, AdminCashController],
  providers: [CashService],
})
export class CashModule {}
