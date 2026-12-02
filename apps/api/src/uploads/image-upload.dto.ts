import { ApiProperty } from '@nestjs/swagger';

/** An intake photo stored for an order's pickup count. Send `key` in PUT /v1/admin/orders/:id/intake. */
export class IntakePhotoUploadDto {
  @ApiProperty({ description: 'Storage key to send in photoKeys' }) key!: string;
  @ApiProperty({ description: 'URL for a thumbnail: a short-lived signed link when photos are private' }) url!: string;
}

export class ImageUploadDto {
  @ApiProperty({
    description:
      'URL of the stored image: public for admin uploads (save it in imageUrl fields); for customer photos, a link to send back with the report or order (short-lived and signed when photos are private)',
  })
  url!: string;
  @ApiProperty() width!: number;
  @ApiProperty() height!: number;
  @ApiProperty({ description: 'Stored size in bytes' }) bytes!: number;
}
