import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Transform } from 'class-transformer';
import { IsBoolean, IsEmail, IsEnum, IsOptional, IsString, Length, MaxLength, ValidateIf } from 'class-validator';
import { customerPhone } from '../common/phone.js';
import { blankToNull } from '../common/transforms.js';
import type { DriverProfile, User } from '../generated/prisma/client.js';
import { ClientApp, DevicePlatform, Role } from '../generated/prisma/enums.js';

export class UserDto {
  @ApiProperty() id!: string;
  /** The number to call: the sign-in number, or the one typed at checkout. Null until a Google customer adds one. */
  @ApiProperty({ example: '+919876543210', nullable: true, type: String }) phone!: string | null;
  /** True when the number signs the user in (confirmed by an SMS code); false when a customer typed it at checkout. */
  @ApiProperty() phoneVerified!: boolean;
  @ApiProperty({ nullable: true, type: String }) name!: string | null;
  @ApiProperty({ nullable: true, type: String }) email!: string | null;
  @ApiProperty({ enum: Role, enumName: 'Role' }) role!: Role;
  @ApiProperty() isActive!: boolean;
  /** False until the customer has entered a name. */
  @ApiProperty() isProfileComplete!: boolean;
  /** Offers and news pushes are on. Order updates are always sent. */
  @ApiProperty() offersPush!: boolean;
  /** Admin view only: a staff or test account, left out of Insights. */
  @ApiPropertyOptional() isTest?: boolean;
  @ApiProperty() createdAt!: Date;
}

export function toUserDto(u: User, opts: { admin?: boolean } = {}): UserDto {
  return {
    id: u.id,
    phone: customerPhone(u),
    phoneVerified: u.phone !== null,
    name: u.name,
    email: u.email,
    role: u.role,
    isActive: u.isActive,
    isProfileComplete: Boolean(u.name),
    offersPush: u.offersPush,
    ...(opts.admin ? { isTest: u.isTest } : {}),
    createdAt: u.createdAt,
  };
}

export class DriverProfileDto {
  @ApiProperty({ nullable: true, type: String }) vehicleNumber!: string | null;
  @ApiProperty({ nullable: true, type: String }) licenseNumber!: string | null;
  @ApiProperty() isOnline!: boolean;
  @ApiProperty({ nullable: true, type: Number }) latitude!: number | null;
  @ApiProperty({ nullable: true, type: Number }) longitude!: number | null;
  @ApiProperty({ nullable: true, type: Date }) locationUpdatedAt!: Date | null;
}

export function toDriverProfileDto(d: DriverProfile): DriverProfileDto {
  return {
    vehicleNumber: d.vehicleNumber,
    licenseNumber: d.licenseNumber,
    isOnline: d.isOnline,
    latitude: d.latitude,
    longitude: d.longitude,
    locationUpdatedAt: d.locationUpdatedAt,
  };
}

export class MeDto extends UserDto {
  @ApiPropertyOptional({ type: DriverProfileDto, nullable: true }) driver!: DriverProfileDto | null;
}

export class UpdateMeDto {
  @ApiPropertyOptional({ example: 'Priya Sharma' })
  @IsOptional()
  @IsString()
  @Length(2, 80)
  name?: string;

  @ApiPropertyOptional({ nullable: true, type: String, example: 'priya@example.com' })
  @IsOptional()
  @Transform(blankToNull)
  @ValidateIf((_, v) => v !== null)
  @IsEmail()
  @MaxLength(120)
  email?: string | null;

  @ApiPropertyOptional({
    example: '9876543210',
    description:
      'Customers only, and only while they have no sign-in number. Any common Indian format; stored as +91XXXXXXXXXX without an SMS code.',
  })
  @IsOptional()
  @IsString()
  @MaxLength(20)
  phone?: string | null;
}

export class RegisterDeviceDto {
  @ApiProperty()
  @IsString()
  @Length(10, 4096)
  fcmToken!: string;

  @ApiProperty({ enum: DevicePlatform, enumName: 'DevicePlatform' })
  @IsEnum(DevicePlatform)
  platform!: DevicePlatform;

  @ApiProperty({ enum: ClientApp, enumName: 'ClientApp' })
  @IsEnum(ClientApp)
  app!: ClientApp;

  /** The app draws order progress itself (Android ongoing notification), so status pushes come to it as data. */
  @ApiPropertyOptional()
  @IsOptional()
  @IsBoolean()
  liveProgress?: boolean;
}

/** Which pushes the customer gets. Order updates (status, payment, problems, referral rewards) cannot be turned off. */
export class NotificationSettingsDto {
  /** Offers and news (campaign pushes). */
  @ApiProperty() offers!: boolean;
  /** Always true: order updates are always sent and cannot be turned off. */
  @ApiProperty({ description: 'Always true' }) orderUpdates!: boolean;
}

export class UpdateNotificationSettingsDto {
  @ApiProperty({ description: 'Offers and news pushes on or off' })
  @IsBoolean()
  offers!: boolean;
}

export class RemoveDeviceDto {
  @ApiProperty()
  @IsString()
  @Length(10, 4096)
  fcmToken!: string;
}
