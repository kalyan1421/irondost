import { Module } from '@nestjs/common';
import { AdminRatingsController, OrderRatingController } from './ratings.controller.js';
import { RatingsService } from './ratings.service.js';

@Module({
  controllers: [OrderRatingController, AdminRatingsController],
  providers: [RatingsService],
  exports: [RatingsService],
})
export class RatingsModule {}
