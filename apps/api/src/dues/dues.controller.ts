import { Controller, Get, Module, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { CurrentUser, Roles } from '../auth/decorators.js';
import type { User } from '../generated/prisma/client.js';
import { Role } from '../generated/prisma/enums.js';
import { AdminDuesPageDto, AdminDuesQuery, CustomerDuesDto, DuesSummaryDto, PaymentMixDto, PaymentMixQuery } from './dues.dto.js';
import { DuesService } from './dues.service.js';

@ApiTags('me')
@ApiBearerAuth()
@Roles(Role.CUSTOMER)
@Controller('me/dues')
export class CustomerDuesController {
  constructor(private readonly dues: DuesService) {}

  /** Delivered orders the customer still owes money for, oldest first. While there is one, booking a new order is refused (409 DUES_OUTSTANDING). */
  @Get()
  mine(@CurrentUser() user: User): Promise<CustomerDuesDto> {
    return this.dues.forCustomer(user.id);
  }
}

@ApiTags('admin · dues')
@ApiBearerAuth()
@Roles(Role.ADMIN, Role.SUPER_ADMIN)
@Controller('admin')
export class AdminDuesController {
  constructor(private readonly dues: DuesService) {}

  /** Delivered orders still unpaid, oldest first. Filter by days since delivery and customer name or phone. */
  @Get('dues')
  list(@Query() q: AdminDuesQuery): Promise<AdminDuesPageDto> {
    return this.dues.adminList(q);
  }

  @Get('dues/summary')
  summary(): Promise<DuesSummaryDto> {
    return this.dues.summary();
  }

  /** Money in by how it arrived (online before the partner came, UPI at the door, UPI to the shop, cash, waived) over IST days. */
  @Get('payments/mix')
  mix(@Query() q: PaymentMixQuery): Promise<PaymentMixDto> {
    return this.dues.paymentMix(q);
  }
}

@Module({
  controllers: [CustomerDuesController, AdminDuesController],
  providers: [DuesService],
  exports: [DuesService],
})
export class DuesModule {}
