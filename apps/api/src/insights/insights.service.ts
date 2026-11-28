import { Injectable } from '@nestjs/common';
import { AppError } from '../common/errors.js';
import { PrismaService } from '../prisma/prisma.service.js';
import type { InsightsDto, InsightsQuery, LapsedCustomerPageDto, LapsedQuery } from './insights.dto.js';

/** Admin Insights, computed on request from orders, users, addresses and ratings (no event counters). */
@Injectable()
export class InsightsService {
  constructor(private readonly prisma: PrismaService) {}

  async insights(_q: InsightsQuery): Promise<InsightsDto> {
    throw AppError.notImplemented('Insights');
  }

  async lapsed(_q: LapsedQuery): Promise<LapsedCustomerPageDto> {
    throw AppError.notImplemented('Insights');
  }
}
