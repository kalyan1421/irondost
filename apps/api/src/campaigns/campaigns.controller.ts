import { Body, Controller, Get, HttpCode, Module, Param, ParseUUIDPipe, Post } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { CurrentUser, Roles } from '../auth/decorators.js';
import type { User } from '../generated/prisma/client.js';
import { Role } from '../generated/prisma/enums.js';
import { NotificationsModule } from '../notifications/notifications.module.js';
import {
  AudienceCountDto,
  CampaignAudienceDto,
  CampaignDto,
  CreateCampaignDto,
  TestCampaignDto,
  TestResultDto,
  toCampaignDto,
} from './campaigns.dto.js';
import { CampaignsService } from './campaigns.service.js';
import { FirstOrderService } from './first-order.service.js';

@ApiTags('admin · campaigns')
@ApiBearerAuth()
@Roles(Role.ADMIN, Role.SUPER_ADMIN)
@Controller('admin/campaigns')
export class AdminCampaignsController {
  constructor(private readonly campaigns: CampaignsService) {}

  /** The latest 100 campaigns, newest first, with how each one went. */
  @Get()
  async list(): Promise<CampaignDto[]> {
    return (await this.campaigns.list()).map(toCampaignDto);
  }

  /** How many customers an audience matches, and how many of them can get a push. */
  @Post('audience-count')
  @HttpCode(200)
  async audienceCount(@Body() dto: CampaignAudienceDto): Promise<AudienceCountDto> {
    return this.campaigns.count(dto);
  }

  /** Sends the message to one customer's phone only. */
  @Post('test')
  @HttpCode(200)
  async test(@CurrentUser() actor: User, @Body() dto: TestCampaignDto): Promise<TestResultDto> {
    return this.campaigns.test(actor, dto);
  }

  /** Sends now, or at `scheduledAt` when it is in the future. */
  @Post()
  async create(@CurrentUser() actor: User, @Body() dto: CreateCampaignDto): Promise<CampaignDto> {
    return toCampaignDto(await this.campaigns.create(actor, dto));
  }

  /** Stops a scheduled campaign before it starts sending. */
  @Post(':id/cancel')
  @HttpCode(200)
  async cancel(@CurrentUser() actor: User, @Param('id', ParseUUIDPipe) id: string): Promise<CampaignDto> {
    return toCampaignDto(await this.campaigns.cancel(actor, id));
  }
}

@Module({
  imports: [NotificationsModule],
  controllers: [AdminCampaignsController],
  providers: [CampaignsService, FirstOrderService],
})
export class CampaignsModule {}
