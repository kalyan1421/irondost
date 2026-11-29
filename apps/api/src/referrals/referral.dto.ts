import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsEnum, IsOptional } from 'class-validator';
import { PageQueryDto } from '../common/pagination.js';
import { OrderStatus, ReferralStatus } from '../generated/prisma/enums.js';

/** A personal ₹50 code the customer earned because a friend's first order was delivered. */
export class ReferralRewardDto {
  @ApiProperty({ example: 'THANKS-7K2Q' }) code!: string;
  @ApiProperty() discountPaise!: number;
  @ApiProperty() validTo!: Date;
  /** When an order used it; null while it is still available. */
  @ApiProperty({ nullable: true, type: Date }) usedAt!: Date | null;
}

/** The customer's invite code and what it has earned. */
export class MyReferralDto {
  @ApiProperty({ example: 'RAVI7K2Q' }) code!: string;
  @ApiProperty({ example: 'https://irondost.in/r/RAVI7K2Q' }) shareUrl!: string;
  /** Ready-made message for the share sheet (includes the link). */
  @ApiProperty() shareText!: string;
  /** What the friend gets off their first order, in paise. */
  @ApiProperty({ example: 5000 }) friendDiscountPaise!: number;
  /** The friend's first order must be at least this much (items total), in paise. */
  @ApiProperty({ example: 20000 }) friendMinOrderPaise!: number;
  /** What the customer earns per friend, in paise. */
  @ApiProperty({ example: 5000 }) rewardPaise!: number;
  /** Friends who placed a first order with the code (not voided). */
  @ApiProperty() joined!: number;
  /** Friends whose first order was delivered, so a reward code was issued. */
  @ApiProperty() rewarded!: number;
  /** Reward codes issued to the customer, newest first. */
  @ApiProperty({ type: [ReferralRewardDto] }) rewards!: ReferralRewardDto[];
}

export class AdminReferralsQuery extends PageQueryDto {
  @ApiPropertyOptional({ enum: ReferralStatus, enumName: 'ReferralStatus' })
  @IsOptional()
  @IsEnum(ReferralStatus)
  status?: ReferralStatus;
}

export class ReferralPersonDto {
  @ApiProperty() id!: string;
  @ApiProperty({ nullable: true, type: String }) name!: string | null;
  @ApiProperty({ nullable: true, type: String }) phone!: string | null;
}

export class ReferralOrderRefDto {
  @ApiProperty() id!: string;
  @ApiProperty() orderNumber!: string;
  @ApiProperty({ enum: OrderStatus, enumName: 'OrderStatus' }) status!: OrderStatus;
  @ApiProperty() totalPaise!: number;
}

export class AdminReferralDto {
  @ApiProperty() id!: string;
  @ApiProperty() code!: string;
  @ApiProperty({ enum: ReferralStatus, enumName: 'ReferralStatus' }) status!: ReferralStatus;
  @ApiProperty({ type: ReferralPersonDto }) referrer!: ReferralPersonDto;
  @ApiProperty({ type: ReferralPersonDto }) friend!: ReferralPersonDto;
  @ApiProperty({ type: ReferralOrderRefDto, nullable: true }) firstOrder!: ReferralOrderRefDto | null;
  /** The referrer's reward code, once issued. */
  @ApiProperty({ nullable: true, type: String }) rewardCode!: string | null;
  @ApiProperty() createdAt!: Date;
  @ApiProperty({ nullable: true, type: Date }) rewardedAt!: Date | null;
}

export class AdminReferralPageDto {
  @ApiProperty({ type: [AdminReferralDto] }) items!: AdminReferralDto[];
  @ApiProperty() page!: number;
  @ApiProperty() pageSize!: number;
  @ApiProperty() total!: number;
}
