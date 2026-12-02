import { Controller, Get, HttpStatus, Logger, Param, Query, Res } from '@nestjs/common';
import { ApiExcludeController } from '@nestjs/swagger';
import type { Response } from 'express';
import { Public } from '../auth/decorators.js';
import { AppError } from '../common/errors.js';
import { FileStorage } from './file-storage.js';
import { checkPhotoLink, isValidPrivatePhotoKey } from './photo-links.js';

/** How long the storage's own signed URL lives. The viewer is sent there straight away, so a minute is plenty. */
const DIRECT_URL_SECONDS = 60;

/**
 * Opens a private photo from a signed link (see photoUrl): the link was made for a viewer allowed to see it, when their
 * order or report was read. It sends the viewer on to a one-minute URL of the file in the private bucket, so the image
 * itself never passes through the API. Not part of the documented API: apps only follow links they were given.
 */
@ApiExcludeController()
@Public()
@Controller('photos')
export class PhotosController {
  private readonly logger = new Logger(PhotosController.name);

  constructor(private readonly storage: FileStorage) {}

  @Get('*key')
  async open(
    @Param('key') rawKey: string | string[],
    @Query('exp') exp: unknown,
    @Query('sig') sig: unknown,
    @Res() res: Response,
  ): Promise<void> {
    const key = Array.isArray(rawKey) ? rawKey.join('/') : rawKey;
    if (!isValidPrivatePhotoKey(key)) throw AppError.notFound('Photo');
    const check = checkPhotoLink(key, exp, sig);
    if (check === 'invalid') throw AppError.forbidden('INVALID_PHOTO_LINK', 'This photo link is not valid.');
    if (check === 'expired') {
      throw new AppError(HttpStatus.GONE, 'PHOTO_LINK_EXPIRED', 'This photo link has expired. Open the order again to see it.');
    }
    let target: string;
    try {
      target = await this.storage.directUrl(key, DIRECT_URL_SECONDS);
    } catch (err) {
      this.logger.error(`Could not open photo ${key}: ${String(err)}`);
      throw new AppError(HttpStatus.SERVICE_UNAVAILABLE, 'PHOTO_UNAVAILABLE', 'The photo cannot be shown right now.');
    }
    res
      .set({
        'Cache-Control': 'private, no-store',
        'Referrer-Policy': 'no-referrer',
        // The admin and partner web apps show these from their own origins.
        'Cross-Origin-Resource-Policy': 'cross-origin',
      })
      .redirect(HttpStatus.FOUND, target);
  }
}
