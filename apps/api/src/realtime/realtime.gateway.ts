import { Logger } from '@nestjs/common';
import { OnEvent } from '@nestjs/event-emitter';
import { OnGatewayConnection, WebSocketGateway, WebSocketServer } from '@nestjs/websockets';
import type { Server, Socket } from 'socket.io';
import { TokenVerifier } from '../auth/token-verifier.js';
import {
  Events,
  type OrderCreatedEvent,
  type OrderRef,
  type OrderRescheduledEvent,
  type OrderStatusChangedEvent,
  type OrderUpdatedEvent,
  type PaymentCapturedEvent,
  type RefundCreatedEvent,
  type RefundFailedEvent,
  type RefundProcessedEvent,
} from '../events.js';
import { Role } from '../generated/prisma/enums.js';
import { PrismaService } from '../prisma/prisma.service.js';

const ADMIN_ROOM = 'admins';
const userRoom = (id: string) => `user:${id}`;

/**
 * Live updates over Socket.IO at path /v1/realtime.
 * Connect with `auth: { token: <Firebase ID token> }`. Each socket joins its
 * user's room (and the admin room for staff). Events carry ids and the new
 * state; clients refetch details over REST when they need them.
 *
 * Server → client events:
 *   order.updated   { orderId, orderNumber, status?, reason }
 *                   reason: created | status_changed | items_changed | payment_changed | details_changed | refund_changed
 *   issue.updated   { orderId, issueId }
 */
@WebSocketGateway({ path: '/v1/realtime', cors: { origin: true, credentials: true } })
export class RealtimeGateway implements OnGatewayConnection {
  private readonly logger = new Logger(RealtimeGateway.name);

  @WebSocketServer() server!: Server;

  constructor(
    private readonly verifier: TokenVerifier,
    private readonly prisma: PrismaService,
  ) {}

  async handleConnection(socket: Socket): Promise<void> {
    try {
      const token = (socket.handshake.auth as { token?: unknown }).token;
      if (typeof token !== 'string' || !token) throw new Error('missing token');
      const identity = await this.verifier.verify(token);
      const user = await this.prisma.user.findUnique({ where: { firebaseUid: identity.uid } });
      if (!user || !user.isActive || user.deletedAt || user.role === Role.DRIVER) throw new Error('unknown or disabled user');
      await socket.join(userRoom(user.id));
      if (user.role === Role.ADMIN || user.role === Role.SUPER_ADMIN) await socket.join(ADMIN_ROOM);
    } catch (err) {
      this.logger.debug(`Rejected socket: ${String(err)}`);
      socket.emit('error', { code: 'UNAUTHORIZED' });
      socket.disconnect(true);
    }
  }

  private toOrderParties(ref: OrderRef, payload: object): void {
    this.server?.to([ADMIN_ROOM, userRoom(ref.customerId)]).emit('order.updated', payload);
  }

  @OnEvent(Events.IssueChanged)
  onIssue(e: { customerId: string; orderId: string; issueId: string }): void {
    this.server?.to([ADMIN_ROOM, userRoom(e.customerId)]).emit('issue.updated', { orderId: e.orderId, issueId: e.issueId });
  }

  @OnEvent(Events.OrderCreated)
  onCreated(e: OrderCreatedEvent): void {
    this.toOrderParties(e, { orderId: e.orderId, orderNumber: e.orderNumber, status: e.status, reason: 'created' });
  }

  @OnEvent(Events.OrderStatusChanged)
  onStatus(e: OrderStatusChangedEvent): void {
    this.toOrderParties(e, { orderId: e.orderId, orderNumber: e.orderNumber, status: e.to, reason: 'status_changed' });
  }

  @OnEvent(Events.OrderUpdated)
  onUpdated(e: OrderUpdatedEvent): void {
    this.toOrderParties(e, { orderId: e.orderId, orderNumber: e.orderNumber, reason: e.reason });
  }

  @OnEvent(Events.OrderRescheduled)
  onRescheduled(e: OrderRescheduledEvent): void {
    this.toOrderParties(e, { orderId: e.orderId, orderNumber: e.orderNumber, status: e.to, reason: 'details_changed' });
  }

  @OnEvent(Events.PaymentCaptured)
  onPayment(e: PaymentCapturedEvent): void {
    this.toOrderParties(e, { orderId: e.orderId, orderNumber: e.orderNumber, reason: 'payment_changed' });
  }

  @OnEvent(Events.RefundCreated)
  @OnEvent(Events.RefundProcessed)
  @OnEvent(Events.RefundFailed)
  onRefund(e: RefundCreatedEvent | RefundProcessedEvent | RefundFailedEvent): void {
    this.toOrderParties(e, { orderId: e.orderId, orderNumber: e.orderNumber, reason: 'refund_changed' });
  }
}
