import { Injectable } from '@nestjs/common';
import { AppError } from '../common/errors.js';
import type { User } from '../generated/prisma/client.js';
import { PrismaService } from '../prisma/prisma.service.js';
import type { AdminReferralDto, AdminReferralPageDto, AdminReferralsQuery, MyReferralDto } from './referral.dto.js';

/** Friend referrals: the customer's invite code, the friend's first-order discount and the referrer's reward. */
@Injectable()
export class ReferralsService {
  constructor(private readonly prisma: PrismaService) {}

  /** The customer's code (created on first call) and what it has earned. */
  async mine(_user: User): Promise<MyReferralDto> {
    throw AppError.notImplemented('Referrals');
  }

  async list(_q: AdminReferralsQuery): Promise<AdminReferralPageDto> {
    throw AppError.notImplemented('Referrals');
  }

  /** Staff cancel a referral (abuse): a pending one earns no reward; an issued reward code is switched off if unused. */
  async void(_id: string, _actor: User): Promise<AdminReferralDto> {
    throw AppError.notImplemented('Referrals');
  }
}
