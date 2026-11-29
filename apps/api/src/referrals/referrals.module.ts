import { Module } from '@nestjs/common';
import { AdminReferralsController, MyReferralController } from './referrals.controller.js';
import { ReferralsListener } from './referrals.listener.js';
import { ReferralsService } from './referrals.service.js';

@Module({
  controllers: [MyReferralController, AdminReferralsController],
  providers: [ReferralsService, ReferralsListener],
  exports: [ReferralsService],
})
export class ReferralsModule {}
