import { Module } from '@nestjs/common';
import { AddressesModule } from '../addresses/addresses.module.js';
import { ReferralsModule } from '../referrals/referrals.module.js';
import { UsersModule } from '../users/users.module.js';
import { AdminController, AdminStaffController } from './admin.controller.js';
import { AdminService } from './admin.service.js';

@Module({
  imports: [AddressesModule, UsersModule, ReferralsModule],
  controllers: [AdminController, AdminStaffController],
  providers: [AdminService],
})
export class AdminModule {}
