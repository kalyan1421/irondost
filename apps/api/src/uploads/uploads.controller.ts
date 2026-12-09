import { ImageUploadDto, IntakePhotoUploadDto } from './image-upload.dto.js';
import { CustomerUploadsController } from './customer-uploads.controller.js';
import { PhotosController } from './photos.controller.js';
import { randomUUID } from 'node:crypto';
import { Body, Controller, HttpCode, HttpStatus, Injectable, Module, Post, UploadedFile, UseInterceptors } from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { ApiBearerAuth, ApiBody, type ApiBodyOptions, ApiConsumes, ApiProperty, ApiTags } from '@nestjs/swagger';
import { IsIn } from 'class-validator';
import { AuditService } from '../audit/audit.service.js';
import { CurrentUser, Roles } from '../auth/decorators.js';
import { AppError } from '../common/errors.js';
import { APP_ENV } from '../config/config.module.js';
import type { Env } from '../config/env.js';
import type { User } from '../generated/prisma/client.js';
import { Role } from '../generated/prisma/enums.js';
import { DELIVERY_PHOTO_PREFIX, DELIVERY_PHOTOS_PER_DAY, deliveryPhotoPrefix } from '../orders/delivery-photos.js';
import { INTAKE_PHOTO_PREFIX, INTAKE_PHOTOS_PER_DAY } from '../orders/intake.js';
import { PrismaService } from '../prisma/prisma.service.js';
import { createFileStorage, FileStorage } from './file-storage.js';
import { IMAGE_PURPOSES, ImageRejectedError, processImage, type ImagePurpose } from './image-processing.js';
import { photoUrl } from './photo-links.js';

export const MAX_UPLOAD_BYTES = 8 * 1024 * 1024;

export class ImageUploadBodyDto {
  @ApiProperty({ enum: IMAGE_PURPOSES, description: 'Decides the maximum size the image is scaled to' })
  @IsIn(IMAGE_PURPOSES)
  purpose!: ImagePurpose;
}


@ApiTags('admin · uploads')
@ApiBearerAuth()
@Roles(Role.ADMIN, Role.SUPER_ADMIN)
@Controller('admin/uploads')
export class UploadsController {
  constructor(
    private readonly storage: FileStorage,
    private readonly audit: AuditService,
  ) {}

  /** Upload an image (max 8 MB). It is cleaned, resized and stored as WebP; use the returned URL in imageUrl. */
  @Post('images')
  @HttpCode(201)
  @ApiConsumes('multipart/form-data')
  @ApiBody({
    schema: {
      type: 'object',
      required: ['file', 'purpose'],
      properties: { file: { type: 'string', format: 'binary' }, purpose: { type: 'string', enum: [...IMAGE_PURPOSES] } },
    },
  })
  @UseInterceptors(FileInterceptor('file', { limits: { fileSize: MAX_UPLOAD_BYTES, files: 1 } }))
  async uploadImage(
    @CurrentUser() actor: User,
    @UploadedFile() file: Express.Multer.File | undefined,
    @Body() body: ImageUploadBodyDto,
  ): Promise<ImageUploadDto> {
    if (!file?.buffer?.length) throw AppError.badRequest('FILE_REQUIRED', 'Choose an image to upload');

    let image;
    try {
      image = await processImage(file.buffer, body.purpose);
    } catch (err) {
      if (err instanceof ImageRejectedError) throw AppError.badRequest('INVALID_IMAGE', err.message);
      throw err;
    }

    const now = new Date();
    const key = `${body.purpose}/${now.getUTCFullYear()}/${String(now.getUTCMonth() + 1).padStart(2, '0')}/${randomUUID()}.webp`;
    await this.storage.put(key, image.data, 'image/webp');
    const url = this.storage.publicUrl(key);
    this.audit.log(actor.id, 'upload.image', 'upload', key, { purpose: body.purpose, bytes: image.data.length });
    return { url, width: image.width, height: image.height, bytes: image.data.length };
  }
}

/** Stores a photo of the clothes at pickup. Staff (admin) and the pickup partner (partner app) upload the same way. */
@Injectable()
export class IntakePhotoUploads {
  constructor(
    private readonly storage: FileStorage,
    private readonly prisma: PrismaService,
  ) {}

  async upload(actor: User, file: Express.Multer.File | undefined): Promise<IntakePhotoUploadDto> {
    if (!file?.buffer?.length) throw AppError.badRequest('FILE_REQUIRED', 'Choose a photo to upload');
    let image;
    try {
      // Same size limits as customer care photos.
      image = await processImage(file.buffer, 'promotion');
    } catch (err) {
      if (err instanceof ImageRejectedError) throw AppError.badRequest('INVALID_IMAGE', err.message);
      throw err;
    }
    const id = randomUUID();
    const key = `${INTAKE_PHOTO_PREFIX}${id}.webp`;
    const day = new Date();
    day.setUTCHours(0, 0, 0, 0);
    const today = await this.prisma.orderIntakePhoto.count({ where: { uploadedById: actor.id, createdAt: { gte: day } } });
    if (today >= INTAKE_PHOTOS_PER_DAY) {
      throw new AppError(HttpStatus.TOO_MANY_REQUESTS, 'PHOTO_LIMIT', `${INTAKE_PHOTOS_PER_DAY} pickup photos a day is the limit`);
    }
    await this.prisma.orderIntakePhoto.create({ data: { id, uploadedById: actor.id, key } });
    try {
      await this.storage.put(key, image.data, 'image/webp');
    } catch (err) {
      await this.prisma.orderIntakePhoto.delete({ where: { id } });
      throw err;
    }
    return { key, url: photoUrl(key) };
  }
}

/** Stores the photo taken at the handover (by a delivery partner or an admin). Same processing and limits as pickup photos. */
@Injectable()
export class DeliveryPhotoUploads {
  constructor(
    private readonly storage: FileStorage,
    private readonly prisma: PrismaService,
  ) {}

  async upload(
    actor: User,
    file: Express.Multer.File | undefined,
    prefix: string = DELIVERY_PHOTO_PREFIX,
  ): Promise<IntakePhotoUploadDto> {
    if (!file?.buffer?.length) throw AppError.badRequest('FILE_REQUIRED', 'Choose a photo to upload');
    let image;
    try {
      image = await processImage(file.buffer, 'promotion');
    } catch (err) {
      if (err instanceof ImageRejectedError) throw AppError.badRequest('INVALID_IMAGE', err.message);
      throw err;
    }
    const id = randomUUID();
    const key = `${prefix}${id}.webp`;
    const day = new Date();
    day.setUTCHours(0, 0, 0, 0);
    const today = await this.prisma.orderDeliveryPhoto.count({ where: { uploadedById: actor.id, createdAt: { gte: day } } });
    if (today >= DELIVERY_PHOTOS_PER_DAY) {
      throw new AppError(HttpStatus.TOO_MANY_REQUESTS, 'PHOTO_LIMIT', `${DELIVERY_PHOTOS_PER_DAY} delivery photos a day is the limit`);
    }
    await this.prisma.orderDeliveryPhoto.create({ data: { id, uploadedById: actor.id, key } });
    try {
      await this.storage.put(key, image.data, 'image/webp');
    } catch (err) {
      await this.prisma.orderDeliveryPhoto.delete({ where: { id } });
      throw err;
    }
    return { key, url: photoUrl(key) };
  }
}

const PHOTO_BODY: ApiBodyOptions = { schema: { type: 'object', required: ['file'], properties: { file: { type: 'string', format: 'binary' } } } };
const PHOTO_FILE = FileInterceptor('file', { limits: { fileSize: MAX_UPLOAD_BYTES, files: 1, fields: 0 } });

@ApiTags('admin · uploads')
@ApiBearerAuth()
@Roles(Role.ADMIN, Role.SUPER_ADMIN)
@Controller('admin/uploads')
export class IntakeUploadsController {
  constructor(
    private readonly photos: IntakePhotoUploads,
    private readonly deliveryPhotos: DeliveryPhotoUploads,
  ) {}

  /**
   * A photo of the clothes at pickup (max 8 MB), cleaned and stored as WebP. Upload one at a time; attach up to 5 to an
   * order with PUT /v1/admin/orders/:id/intake. A photo that is never attached is not shown anywhere.
   */
  @Post('intake-photos')
  @HttpCode(201)
  @ApiConsumes('multipart/form-data')
  @ApiBody(PHOTO_BODY)
  @UseInterceptors(PHOTO_FILE)
  uploadIntakePhoto(@CurrentUser() actor: User, @UploadedFile() file: Express.Multer.File | undefined): Promise<IntakePhotoUploadDto> {
    return this.photos.upload(actor, file);
  }

  /**
   * A photo of the handover at the customer's door (max 8 MB), cleaned and stored as WebP under this staff member's
   * prefix; the same limits as partner delivery photos. Upload one at a time; send up to 3 keys as photoKeys with
   * POST /v1/admin/orders/:id/status (status DELIVERED), within 12 hours.
   */
  @Post('delivery-photos')
  @HttpCode(201)
  @ApiConsumes('multipart/form-data')
  @ApiBody(PHOTO_BODY)
  @UseInterceptors(PHOTO_FILE)
  uploadDeliveryPhoto(@CurrentUser() actor: User, @UploadedFile() file: Express.Multer.File | undefined): Promise<IntakePhotoUploadDto> {
    return this.deliveryPhotos.upload(actor, file, deliveryPhotoPrefix(actor.id));
  }
}

@ApiTags('driver')
@ApiBearerAuth()
@Roles(Role.DRIVER)
@Controller('driver/uploads')
export class DriverUploadsController {
  constructor(
    private readonly photos: IntakePhotoUploads,
    private readonly deliveryPhotos: DeliveryPhotoUploads,
  ) {}

  /**
   * A photo of the clothes at the customer's door (max 8 MB), cleaned and stored as WebP; the same limits as staff intake
   * photos. Upload one at a time; attach 1 to 5 with PUT /v1/driver/orders/:id/pickup-photos.
   */
  @Post('pickup-photos')
  @HttpCode(201)
  @ApiConsumes('multipart/form-data')
  @ApiBody(PHOTO_BODY)
  @UseInterceptors(PHOTO_FILE)
  uploadPickupPhoto(@CurrentUser() actor: User, @UploadedFile() file: Express.Multer.File | undefined): Promise<IntakePhotoUploadDto> {
    return this.photos.upload(actor, file);
  }

  /**
   * A photo of the handover at the customer's door (max 8 MB), cleaned and stored as WebP; the same limits as pickup
   * photos. Upload one at a time; send 1 to 3 keys as photoKeys with POST /v1/driver/orders/:id/delivered, within 12 hours.
   */
  @Post('delivery-photos')
  @HttpCode(201)
  @ApiConsumes('multipart/form-data')
  @ApiBody(PHOTO_BODY)
  @UseInterceptors(PHOTO_FILE)
  uploadDeliveryPhoto(@CurrentUser() actor: User, @UploadedFile() file: Express.Multer.File | undefined): Promise<IntakePhotoUploadDto> {
    return this.deliveryPhotos.upload(actor, file);
  }
}

@Module({
  controllers: [UploadsController, IntakeUploadsController, DriverUploadsController, CustomerUploadsController, PhotosController],
  exports: [FileStorage],
  providers: [IntakePhotoUploads, DeliveryPhotoUploads, { provide: FileStorage, inject: [APP_ENV], useFactory: (env: Env) => createFileStorage(env) }],
})
export class UploadsModule {}
