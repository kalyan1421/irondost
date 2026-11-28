import { CanActivate, ExecutionContext, HttpStatus, Injectable, UnauthorizedException } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { AppError } from '../common/errors.js';
import type { Role } from '../generated/prisma/enums.js';
import { PrismaService } from '../prisma/prisma.service.js';
import { ALLOW_UNREGISTERED, IS_PUBLIC, OPTIONAL_AUTH, ROLES, type AuthedRequest } from './decorators.js';
import { TokenVerifier } from './token-verifier.js';

/**
 * Global guard: every route needs a valid token unless marked @Public().
 * Loads the caller's user record and enforces @Roles().
 */
@Injectable()
export class AuthGuard implements CanActivate {
  constructor(
    private readonly reflector: Reflector,
    private readonly verifier: TokenVerifier,
    private readonly prisma: PrismaService,
  ) {}

  async canActivate(ctx: ExecutionContext): Promise<boolean> {
    if (ctx.getType() !== 'http') return true;
    const targets = [ctx.getHandler(), ctx.getClass()];
    if (this.reflector.getAllAndOverride<boolean>(IS_PUBLIC, targets)) {
      if (this.reflector.getAllAndOverride<boolean>(OPTIONAL_AUTH, targets)) await this.identifyIfPossible(ctx.switchToHttp().getRequest<AuthedRequest>());
      return true;
    }

    const req = ctx.switchToHttp().getRequest<AuthedRequest>();
    const header = req.headers.authorization ?? '';
    const [scheme, token] = header.split(' ');
    if (scheme !== 'Bearer' || !token) throw new UnauthorizedException('Missing bearer token');

    req.identity = await this.verifier.verify(token);

    const user = await this.prisma.user.findUnique({ where: { firebaseUid: req.identity.uid } });
    if (!user) {
      if (this.reflector.getAllAndOverride<boolean>(ALLOW_UNREGISTERED, targets)) return true;
      throw new AppError(HttpStatus.UNAUTHORIZED, 'SESSION_REQUIRED', 'Call POST /v1/auth/session first');
    }
    if (!user.isActive || user.deletedAt) {
      throw AppError.forbidden('ACCOUNT_DISABLED', 'This account is disabled');
    }
    req.user = user;

    const roles = this.reflector.getAllAndOverride<Role[] | undefined>(ROLES, targets);
    if (roles && !roles.includes(user.role)) {
      throw AppError.forbidden('FORBIDDEN_ROLE', 'You do not have access to this resource');
    }
    return true;
  }

  /** For @OptionalAuth(): a valid token of an active user sets req.user; anything else leaves the caller anonymous. */
  private async identifyIfPossible(req: AuthedRequest): Promise<void> {
    const [scheme, token] = (req.headers.authorization ?? '').split(' ');
    if (scheme !== 'Bearer' || !token) return;
    try {
      const identity = await this.verifier.verify(token);
      const user = await this.prisma.user.findUnique({ where: { firebaseUid: identity.uid } });
      if (user && user.isActive && !user.deletedAt) req.user = user;
    } catch {
      // An expired or bad token on a public route is the same as no token.
    }
  }
}
