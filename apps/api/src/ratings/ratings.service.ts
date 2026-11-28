import { Injectable } from '@nestjs/common';
import { AppError } from '../common/errors.js';
import type { User } from '../generated/prisma/client.js';
import type { OrderRatingDto } from '../orders/order.dto.js';
import { PrismaService } from '../prisma/prisma.service.js';
import type { AdminRatingPageDto, AdminRatingsQuery, RateOrderDto } from './rating.dto.js';

@Injectable()
export class RatingsService {
  constructor(private readonly prisma: PrismaService) {}

  /** Saves or replaces the customer's rating of their own delivered order (within the rating window). */
  async rate(_user: User, _orderId: string, _dto: RateOrderDto): Promise<OrderRatingDto> {
    throw AppError.notImplemented('Order ratings');
  }

  async list(_q: AdminRatingsQuery): Promise<AdminRatingPageDto> {
    throw AppError.notImplemented('Order ratings');
  }
}
