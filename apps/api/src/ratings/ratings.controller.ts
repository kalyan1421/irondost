import { Body, Controller, Get, Param, ParseUUIDPipe, Put, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { CurrentUser, Roles } from '../auth/decorators.js';
import type { User } from '../generated/prisma/client.js';
import { Role } from '../generated/prisma/enums.js';
import { OrderRatingDto } from '../orders/order.dto.js';
import { AdminRatingPageDto, AdminRatingsQuery, RateOrderDto } from './rating.dto.js';
import { RatingsService } from './ratings.service.js';

@ApiTags('orders')
@ApiBearerAuth()
@Roles(Role.CUSTOMER)
@Controller('orders')
export class OrderRatingController {
  constructor(private readonly ratings: RatingsService) {}

  /**
   * Rates a delivered order 1–5 stars, or changes the rating, for 14 days after delivery. NOT_FOUND for someone else's
   * order; ORDER_NOT_DELIVERED (409) before delivery; RATING_CLOSED (409) after the window.
   */
  @Put(':id/rating')
  rate(@CurrentUser() user: User, @Param('id', ParseUUIDPipe) id: string, @Body() dto: RateOrderDto): Promise<OrderRatingDto> {
    return this.ratings.rate(user, id, dto);
  }
}

@ApiTags('admin · ratings')
@ApiBearerAuth()
@Roles(Role.ADMIN, Role.SUPER_ADMIN)
@Controller('admin/ratings')
export class AdminRatingsController {
  constructor(private readonly ratings: RatingsService) {}

  /** Ratings, newest first, with the average over the filtered set. */
  @Get()
  list(@Query() q: AdminRatingsQuery): Promise<AdminRatingPageDto> {
    return this.ratings.list(q);
  }
}
