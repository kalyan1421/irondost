import { Controller, Get, Module, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { Roles } from '../auth/decorators.js';
import { Role } from '../generated/prisma/enums.js';
import { InsightsDto, InsightsQuery, LapsedCustomerPageDto, LapsedQuery } from './insights.dto.js';
import { InsightsService } from './insights.service.js';

@ApiTags('admin · insights')
@ApiBearerAuth()
@Roles(Role.ADMIN, Role.SUPER_ADMIN)
@Controller('admin/insights')
export class InsightsController {
  constructor(private readonly insightsService: InsightsService) {}

  /** Repeat and lapsed customers, on-time rates, localities, sign-up funnel and ratings for an IST date range (≤ 180 days). */
  @Get()
  insights(@Query() q: InsightsQuery): Promise<InsightsDto> {
    return this.insightsService.insights(q);
  }

  /** Customers whose last order was at least `days` ago, longest ago first, with their phone to call. */
  @Get('lapsed')
  lapsed(@Query() q: LapsedQuery): Promise<LapsedCustomerPageDto> {
    return this.insightsService.lapsed(q);
  }
}

@Module({ controllers: [InsightsController], providers: [InsightsService] })
export class InsightsModule {}
