import { HttpException, HttpStatus } from '@nestjs/common';

/**
 * Error with a stable machine-readable `code` that the apps can branch on.
 * Response body: { statusCode, code, message, details? }
 */
export class AppError extends HttpException {
  constructor(
    status: HttpStatus,
    readonly code: string,
    message: string,
    readonly details?: Record<string, unknown>,
  ) {
    super({ statusCode: status, code, message, ...(details ? { details } : {}) }, status);
  }

  static badRequest(code: string, message: string, details?: Record<string, unknown>): AppError {
    return new AppError(HttpStatus.BAD_REQUEST, code, message, details);
  }

  static notFound(what: string): AppError {
    return new AppError(HttpStatus.NOT_FOUND, 'NOT_FOUND', `${what} not found`);
  }

  static forbidden(code: string, message: string): AppError {
    return new AppError(HttpStatus.FORBIDDEN, code, message);
  }

  /** A route whose contract is published but whose logic has not shipped yet (release 2.2 contract commit). */
  static notImplemented(what: string): AppError {
    return new AppError(HttpStatus.NOT_IMPLEMENTED, 'NOT_IMPLEMENTED', `${what} is not available yet`);
  }

  static conflict(code: string, message: string, details?: Record<string, unknown>): AppError {
    return new AppError(HttpStatus.CONFLICT, code, message, details);
  }

  /** 422: the request was understood but its content is wrong (e.g. a wrong delivery code). */
  static unprocessable(code: string, message: string, details?: Record<string, unknown>): AppError {
    return new AppError(HttpStatus.UNPROCESSABLE_ENTITY, code, message, details);
  }

  /** 423: the resource is locked (e.g. too many wrong delivery codes). */
  static locked(code: string, message: string, details?: Record<string, unknown>): AppError {
    return new AppError(HttpStatus.LOCKED, code, message, details);
  }
}
