import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Transform, Type } from 'class-transformer';
import { ArrayMaxSize, ArrayUnique, IsArray, IsIn, IsInt, IsOptional, IsString, IsUUID, Matches, Max, Min } from 'class-validator';
import { PageQueryDto } from '../common/pagination.js';
import { MaxCodePoints } from '../common/validators.js';
import { RATING_COMMENT_MAX, RATING_TAGS, type RatingTag } from './rating-rules.js';

export class RateOrderDto {
  @ApiProperty({ minimum: 1, maximum: 5, example: 5 })
  @IsInt()
  @Min(1)
  @Max(5)
  stars!: number;

  @ApiPropertyOptional({ maxLength: RATING_COMMENT_MAX, example: 'Crisp ironing, on time' })
  @IsOptional()
  @Transform(({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value))
  @IsString()
  @MaxCodePoints(RATING_COMMENT_MAX)
  comment?: string;

  @ApiPropertyOptional({ enum: RATING_TAGS, enumName: 'RatingTag', isArray: true, description: 'What stood out. Replaces the earlier tags.' })
  @IsOptional()
  @IsArray()
  @ArrayMaxSize(RATING_TAGS.length)
  @ArrayUnique()
  @IsIn(RATING_TAGS, { each: true })
  tags?: RatingTag[];
}

export class AdminRatingsQuery extends PageQueryDto {
  @ApiPropertyOptional({ example: '2026-11-01', description: 'Rated on or after (IST date)' })
  @IsOptional()
  @Matches(/^\d{4}-\d{2}-\d{2}$/)
  from?: string;

  @ApiPropertyOptional({ example: '2026-11-30', description: 'Rated on or before (IST date, inclusive)' })
  @IsOptional()
  @Matches(/^\d{4}-\d{2}-\d{2}$/)
  to?: string;

  @ApiPropertyOptional({ minimum: 1, maximum: 5, description: 'Only ratings of this many stars or fewer, e.g. 3 for the low list' })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(5)
  maxStars?: number;

  @ApiPropertyOptional({ description: 'Only orders this partner picked up or delivered' })
  @IsOptional()
  @IsUUID()
  driverId?: string;
}

export class RatingPartyDto {
  @ApiProperty() id!: string;
  @ApiProperty({ nullable: true, type: String }) name!: string | null;
}

export class AdminRatingDto {
  @ApiProperty() id!: string;
  @ApiProperty() orderId!: string;
  @ApiProperty() orderNumber!: string;
  @ApiProperty({ minimum: 1, maximum: 5 }) stars!: number;
  @ApiProperty({ nullable: true, type: String }) comment!: string | null;
  @ApiProperty({ enum: RATING_TAGS, enumName: 'RatingTag', isArray: true }) tags!: RatingTag[];
  @ApiProperty({ type: RatingPartyDto }) customer!: RatingPartyDto;
  @ApiProperty({ type: RatingPartyDto, nullable: true }) pickupDriver!: RatingPartyDto | null;
  @ApiProperty({ type: RatingPartyDto, nullable: true }) deliveryDriver!: RatingPartyDto | null;
  @ApiProperty() createdAt!: Date;
  @ApiProperty() updatedAt!: Date;
}

export class AdminRatingPageDto {
  @ApiProperty({ type: [AdminRatingDto] }) items!: AdminRatingDto[];
  @ApiProperty() page!: number;
  @ApiProperty() pageSize!: number;
  @ApiProperty() total!: number;
  /** Average stars over every rating matching the filters (not just this page). Null when there are none. */
  @ApiProperty({ nullable: true, type: Number }) averageStars!: number | null;
}
