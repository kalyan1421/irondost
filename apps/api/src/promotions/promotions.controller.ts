import { Body, Controller, Delete, Get, Param, ParseUUIDPipe, Patch, Post, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { AuditService } from '../audit/audit.service.js';
import { CurrentUser, CurrentUserOrNull, OptionalAuth, Roles } from '../auth/decorators.js';
import { Clock } from '../common/clock.js';
import { AppError } from '../common/errors.js';
import { DeleteResultDto } from '../common/pagination.js';
import type { Prisma, User } from '../generated/prisma/client.js';
import { OrderStatus, PromotionKind, Role } from '../generated/prisma/enums.js';
import { PrismaService } from '../prisma/prisma.service.js';
import { AdminPromotionsQuery, CreatePromotionDto, PromotionDto, toPromotionDto, UpdatePromotionDto } from './promotion.dto.js';

@ApiTags('promotions')
@Controller('promotions')
export class PromotionsController {
  constructor(
    private readonly prisma: PrismaService,
    private readonly clock: Clock,
  ) {}

  /**
   * Promotions currently running, for the home screen and Offers. Codes are validated when quoting an order. The referral
   * discount is never listed; a signed-in customer also sees their own unused referral reward codes (nobody else does).
   */
  @OptionalAuth()
  @Get()
  async active(@CurrentUserOrNull() user: User | null): Promise<PromotionDto[]> {
    const now = this.clock.now();
    const own: Prisma.PromotionWhereInput[] =
      user?.role === Role.CUSTOMER
        ? [{ kind: PromotionKind.REFERRAL_REWARD, ownerId: user.id, orders: { none: { status: { not: OrderStatus.CANCELLED } } } }]
        : [];
    const rows = await this.prisma.promotion.findMany({
      where: { isActive: true, validFrom: { lte: now }, validTo: { gt: now }, OR: [{ kind: PromotionKind.PUBLIC }, ...own] },
      orderBy: { validTo: 'asc' },
    });
    const used = await redemptionCounts(this.prisma, rows.map((r) => r.id));
    // A capped offer that has run out is no longer shown.
    return rows
      .map((p) => toPromotionDto(p, used.get(p.id) ?? 0))
      .filter((p) => p.remainingRedemptions === null || p.remainingRedemptions > 0);
  }
}

@ApiTags('admin · promotions')
@ApiBearerAuth()
@Roles(Role.ADMIN, Role.SUPER_ADMIN)
@Controller('admin/promotions')
export class AdminPromotionsController {
  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
  ) {}

  /**
   * Promotions, newest first. Referrers' personal reward codes (one per delivered referral) are left out unless asked for,
   * so the list stays short; GET /v1/admin/referrals shows them with their referral.
   */
  @Get()
  async list(@Query() q: AdminPromotionsQuery): Promise<PromotionDto[]> {
    const rows = await this.prisma.promotion.findMany({
      where: q.includeRewards ? {} : { kind: { not: PromotionKind.REFERRAL_REWARD } },
      orderBy: { createdAt: 'desc' },
      take: q.includeRewards ? 500 : undefined,
    });
    const used = await redemptionCounts(this.prisma, rows.map((r) => r.id));
    return rows.map((p) => toPromotionDto(p, used.get(p.id) ?? 0));
  }

  @Post()
  async create(@CurrentUser() actor: User, @Body() dto: CreatePromotionDto): Promise<PromotionDto> {
    validate(dto.discountType, dto.discountValue, dto.validFrom, dto.validTo);
    const p = await this.prisma.promotion.create({ data: dto });
    this.audit.log(actor.id, 'promotion.created', 'promotion', p.id, dto);
    return toPromotionDto(p);
  }

  @Patch(':id')
  async update(
    @CurrentUser() actor: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdatePromotionDto,
  ): Promise<PromotionDto> {
    const current = await this.prisma.promotion.findUnique({ where: { id } });
    if (!current) throw AppError.notFound('Promotion');
    if (current.kind !== PromotionKind.PUBLIC && !onlySwitchesOnOrOff(dto)) {
      throw AppError.conflict('SYSTEM_PROMOTION', 'Referral discounts and reward codes can only be switched on or off');
    }
    validate(
      dto.discountType ?? current.discountType,
      dto.discountValue ?? current.discountValue,
      dto.validFrom ?? current.validFrom,
      dto.validTo ?? current.validTo,
    );
    const p = await this.prisma.promotion.update({ where: { id }, data: dto });
    this.audit.log(actor.id, 'promotion.updated', 'promotion', id, dto);
    const used = await redemptionCounts(this.prisma, [id]);
    return toPromotionDto(p, used.get(id) ?? 0);
  }

  /** Used promotions are deactivated instead of deleted. */
  @Delete(':id')
  async remove(@CurrentUser() actor: User, @Param('id', ParseUUIDPipe) id: string): Promise<DeleteResultDto> {
    const current = await this.prisma.promotion.findUnique({ where: { id }, select: { kind: true } });
    if (!current) throw AppError.notFound('Promotion');
    if (current.kind !== PromotionKind.PUBLIC) {
      throw AppError.conflict('SYSTEM_PROMOTION', 'Referral discounts and reward codes cannot be deleted; switch them off instead');
    }
    const used = await this.prisma.order.count({ where: { promotionId: id } });
    if (used > 0) await this.prisma.promotion.update({ where: { id }, data: { isActive: false } });
    else await this.prisma.promotion.delete({ where: { id } });
    this.audit.log(actor.id, used > 0 ? 'promotion.deactivated' : 'promotion.deleted', 'promotion', id);
    return { deleted: used === 0 };
  }
}

/** Orders that used each promotion, not counting cancelled ones. */
async function redemptionCounts(prisma: PrismaService, ids: string[]): Promise<Map<string, number>> {
  if (ids.length === 0) return new Map();
  const rows = await prisma.order.groupBy({
    by: ['promotionId'],
    where: { promotionId: { in: ids }, status: { not: OrderStatus.CANCELLED } },
    _count: { _all: true },
  });
  return new Map(rows.flatMap((r) => (r.promotionId ? [[r.promotionId, r._count._all] as const] : [])));
}

/** True when an update changes nothing but isActive (all a referral promotion allows). */
export function onlySwitchesOnOrOff(dto: object): boolean {
  return Object.entries(dto).every(([key, value]) => key === 'isActive' || value === undefined);
}

function validate(type: string, value: number, from: Date, to: Date): void {
  if (type === 'PERCENT' && (value < 1 || value > 100)) {
    throw AppError.badRequest('INVALID_DISCOUNT', 'Percentage discount must be between 1 and 100');
  }
  if (to <= from) throw AppError.badRequest('INVALID_WINDOW', 'validTo must be after validFrom');
}
