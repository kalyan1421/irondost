import { Controller, Get, HttpCode, Param, ParseUUIDPipe, Post, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { CurrentUser, Roles } from '../auth/decorators.js';
import type { User } from '../generated/prisma/client.js';
import { Role } from '../generated/prisma/enums.js';
import { AdminReferralDto, AdminReferralPageDto, AdminReferralsQuery, MyReferralDto } from './referral.dto.js';
import { ReferralsService } from './referrals.service.js';

@ApiTags('me')
@ApiBearerAuth()
@Roles(Role.CUSTOMER)
@Controller('me/referral')
export class MyReferralController {
  constructor(private readonly referrals: ReferralsService) {}

  /** The customer's invite code (created on first call), share link and text, and the reward codes earned so far. */
  @Get()
  mine(@CurrentUser() user: User): Promise<MyReferralDto> {
    return this.referrals.mine(user);
  }
}

@ApiTags('admin · referrals')
@ApiBearerAuth()
@Roles(Role.ADMIN, Role.SUPER_ADMIN)
@Controller('admin/referrals')
export class AdminReferralsController {
  constructor(private readonly referrals: ReferralsService) {}

  /** Referrals, newest first. */
  @Get()
  list(@Query() q: AdminReferralsQuery): Promise<AdminReferralPageDto> {
    return this.referrals.list(q);
  }

  /** Cancels a referral: no reward is issued, and an unused reward code is switched off. */
  @Post(':id/void')
  @HttpCode(200)
  void(@CurrentUser() actor: User, @Param('id', ParseUUIDPipe) id: string): Promise<AdminReferralDto> {
    return this.referrals.void(id, actor);
  }
}
