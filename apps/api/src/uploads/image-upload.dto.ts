import { ApiProperty } from '@nestjs/swagger';

/** An intake photo stored for an order's pickup count. Send `key` in PUT /v1/admin/orders/:id/intake. */
export class IntakePhotoUploadDto {
  @ApiProperty({ description: 'Storage key to send in photoKeys' }) key!: string;
  @ApiProperty({ description: 'Public URL, for a thumbnail' }) url!: string;
}

export class ImageUploadDto {
  @ApiProperty({ description: 'Public URL to save in imageUrl fields' }) url!: string;
  @ApiProperty() width!: number;
  @ApiProperty() height!: number;
  @ApiProperty({ description: 'Stored size in bytes' }) bytes!: number;
}
