import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Transform, Type } from 'class-transformer';
import {
  ArrayMaxSize,
  ArrayMinSize,
  IsArray,
  IsDate,
  IsEnum,
  IsInt,
  IsOptional,
  IsString,
  IsUUID,
  Matches,
  MaxLength,
  Min,
  MinLength,
  Validate,
  ValidateIf,
  type ValidatorConstraintInterface,
  ValidatorConstraint,
} from 'class-validator';
import { blankToNull } from '../common/transforms.js';
import { IsImageUrl } from '../common/validators.js';
import type { Campaign, User } from '../generated/prisma/client.js';
import { CampaignAudience, CampaignStatus } from '../generated/prisma/enums.js';
import { isCampaignLink } from './audience.js';

@ValidatorConstraint({ name: 'campaignLink' })
class CampaignLinkConstraint implements ValidatorConstraintInterface {
  validate(value: unknown): boolean {
    return typeof value === 'string' && isCampaignLink(value);
  }
  defaultMessage(): string {
    return 'link must be an app route such as /offers, or an https:// address';
  }
}

const trim = ({ value }: { value: unknown }): unknown => (typeof value === 'string' ? value.trim() : value);

/** Who to send to. Shared by the audience preview and the campaign itself. */
export class CampaignAudienceDto {
  @ApiProperty({ enum: CampaignAudience, enumName: 'CampaignAudience' })
  @IsEnum(CampaignAudience)
  audience!: CampaignAudience;

  @ApiPropertyOptional({ type: [String], description: 'AREA only: 6-digit PIN codes' })
  @ValidateIf((o: CampaignAudienceDto) => o.audience === CampaignAudience.AREA)
  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(50)
  @Matches(/^\d{6}$/, { each: true, message: 'each PIN code must be 6 digits' })
  pincodes?: string[];

  @ApiPropertyOptional({ type: Number, description: 'INACTIVE only: no order in this many days' })
  @ValidateIf((o: CampaignAudienceDto) => o.audience === CampaignAudience.INACTIVE)
  @IsInt()
  @Min(1)
  inactiveDays?: number;
}

export class CreateCampaignDto extends CampaignAudienceDto {
  @ApiProperty({ maxLength: 65 })
  @Transform(trim)
  @IsString()
  @MinLength(1)
  @MaxLength(65)
  title!: string;

  @ApiProperty({ maxLength: 240 })
  @Transform(trim)
  @IsString()
  @MinLength(1)
  @MaxLength(240)
  body!: string;

  @ApiPropertyOptional({ nullable: true, type: String })
  @IsOptional()
  @Transform(blankToNull)
  @ValidateIf((_, v) => v !== null)
  @IsImageUrl()
  imageUrl?: string | null;

  @ApiPropertyOptional({ nullable: true, type: String, description: 'App route (/offers, /orders/<id>) or https URL' })
  @IsOptional()
  @Transform(blankToNull)
  @ValidateIf((_, v) => v !== null)
  @Validate(CampaignLinkConstraint)
  @MaxLength(300)
  link?: string | null;

  @ApiPropertyOptional({ nullable: true, type: Date, description: 'Send later; leave empty to send now. A time more than a minute in the past is refused (SCHEDULE_IN_PAST).' })
  @IsOptional()
  @Transform(blankToNull)
  @ValidateIf((_, v) => v !== null)
  @Type(() => Date)
  @IsDate()
  scheduledAt?: Date | null;

  @ApiPropertyOptional({
    format: 'uuid',
    description:
      'A new UUID per "Send" press. Retrying the same request with the same value returns the campaign it already created ' +
      '(nothing is sent twice).',
  })
  @IsOptional()
  @IsUUID()
  clientRequestId?: string;
}

/** A one-off preview of the message to one customer's phone, before sending it to everyone. */
export class TestCampaignDto extends CreateCampaignDto {
  @ApiProperty({ description: 'Mobile number of the customer to send the test to, e.g. +919876543210' })
  @Transform(trim)
  @IsString()
  @Matches(/^\+?\d{10,13}$/, { message: 'phone must be a mobile number' })
  phone!: string;
}

export class AudienceCountDto {
  @ApiProperty({ description: 'Customers who match' }) customers!: number;
  @ApiProperty({ description: 'Of those, how many have the app registered for notifications' }) reachable!: number;
}

export class TestResultDto {
  @ApiProperty() delivered!: boolean;
  @ApiProperty({ description: 'Devices the test was sent to' }) devices!: number;
}

export class CampaignDto {
  @ApiProperty() id!: string;
  @ApiProperty() title!: string;
  @ApiProperty() body!: string;
  @ApiProperty({ nullable: true, type: String }) imageUrl!: string | null;
  @ApiProperty({ nullable: true, type: String }) link!: string | null;
  @ApiProperty({ enum: CampaignAudience, enumName: 'CampaignAudience' }) audience!: CampaignAudience;
  @ApiProperty({ type: [String] }) pincodes!: string[];
  @ApiProperty({ nullable: true, type: Number }) inactiveDays!: number | null;
  @ApiProperty({ enum: CampaignStatus, enumName: 'CampaignStatus' }) status!: CampaignStatus;
  @ApiProperty() scheduledAt!: Date;
  @ApiProperty({ nullable: true, type: Date }) sentAt!: Date | null;
  @ApiProperty() recipientCount!: number;
  @ApiProperty() deliveredCount!: number;
  @ApiProperty() failedCount!: number;
  @ApiProperty() noDeviceCount!: number;
  @ApiProperty({ nullable: true, type: String }) error!: string | null;
  @ApiProperty({ nullable: true, type: String }) createdByName!: string | null;
  @ApiProperty() createdAt!: Date;
}

export function toCampaignDto(c: Campaign & { createdBy?: Pick<User, 'name'> | null }): CampaignDto {
  return {
    id: c.id,
    title: c.title,
    body: c.body,
    imageUrl: c.imageUrl,
    link: c.link,
    audience: c.audience,
    pincodes: c.pincodes,
    inactiveDays: c.inactiveDays,
    status: c.status,
    scheduledAt: c.scheduledAt,
    sentAt: c.sentAt,
    recipientCount: c.recipientCount,
    deliveredCount: c.deliveredCount,
    failedCount: c.failedCount,
    noDeviceCount: c.noDeviceCount,
    error: c.error,
    createdByName: c.createdBy?.name ?? null,
    createdAt: c.createdAt,
  };
}
