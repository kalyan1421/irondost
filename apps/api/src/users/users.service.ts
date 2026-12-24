import { Injectable, Logger } from '@nestjs/common';
import { FirebaseService } from '../auth/firebase.service.js';
import { AppError } from '../common/errors.js';
import { normalizeIndianPhone } from '../common/phone.js';
import { ClientApp, OrderStatus, Role } from '../generated/prisma/enums.js';
import { Prisma, type User } from '../generated/prisma/client.js';
import { PrismaService } from '../prisma/prisma.service.js';
import { FileStorage } from '../uploads/file-storage.js';
import {
  toUserDto,
  type MeDto,
  type NotificationSettingsDto,
  type RegisterDeviceDto,
  type UpdateMeDto,
  type UpdateNotificationSettingsDto,
} from './user.dto.js';

/** Shown instead of the name on a deleted customer's orders. */
export const DELETED_CUSTOMER = 'Deleted customer';

const TERMINAL: OrderStatus[] = [OrderStatus.DELIVERED, OrderStatus.CANCELLED];

/** An order's address copy reduced to its area, city, state and PIN code, with the contact replaced (SQL, per column). */
const ERASED_ADDRESS = (column: 'pickup_address' | 'delivery_address') => {
  const c = Prisma.raw(column);
  return Prisma.sql`jsonb_build_object(
    'label', CASE WHEN ${c}->>'label' IN ('Home', 'Work', 'Other') THEN ${c}->>'label' ELSE 'Other' END,
    'formatted', concat_ws(', ', NULLIF(${c}->>'area', ''), ${c}->>'city'),
    'houseNo', '', 'building', NULL, 'street', '', 'area', ${c}->'area', 'landmark', NULL,
    'city', ${c}->'city', 'state', ${c}->'state', 'pincode', ${c}->'pincode',
    'latitude', NULL, 'longitude', NULL, 'contactName', ${DELETED_CUSTOMER}::text, 'contactPhone', '')`;
};

@Injectable()
export class UsersService {
  private readonly logger = new Logger(UsersService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly firebase: FirebaseService,
    private readonly storage: FileStorage,
  ) {}

  async me(user: User): Promise<MeDto> {
    return { ...toUserDto(user), driver: null };
  }

  async update(user: User, dto: UpdateMeDto): Promise<MeDto> {
    const contactPhone = this.contactPhoneFor(user, dto.phone);
    // The customer app's generated client writes every field, so saving only a number also sends `"email": null`. That used
    // to delete the email a Google customer signed in with (found 24 Dec 2026). A save with a number never clears the email;
    // the profile form, which can, sends no number.
    const keepEmail = dto.email === null && !!dto.phone;
    const updated = await this.prisma.user.update({
      where: { id: user.id },
      data: {
        name: dto.name?.trim(),
        email: keepEmail ? undefined : dto.email === null ? null : dto.email?.trim().toLowerCase(),
        ...(contactPhone ? { contactPhone } : {}),
      },
    });
    return this.me(updated);
  }

  /**
   * The number a customer typed at checkout, ready to store, or null when there is nothing to change. It is not verified by
   * an SMS code, so it goes in `contactPhone`, never in the unique sign-in `phone`. A customer who signed in with a phone
   * code already has a verified number, which cannot be swapped for an unverified one here.
   */
  private contactPhoneFor(user: User, input: string | null | undefined): string | null {
    // The customer app's generated client sends `"phone": null` with every name or email save (it writes every field).
    // Null means "not changing the number", exactly like leaving it out; before 2 Dec 2026 it crashed with a 500.
    if (input === undefined || input === null) return null;
    if (user.role !== Role.CUSTOMER) {
      throw AppError.forbidden('PHONE_MANAGED', 'Staff numbers are changed by an administrator');
    }
    const phone = normalizeIndianPhone(input);
    if (!phone) throw AppError.badRequest('INVALID_PHONE', 'Enter a valid 10-digit Indian mobile number');
    if (user.phone) {
      if (user.phone === phone) return null;
      throw AppError.badRequest('PHONE_VERIFIED', 'Your number is verified with a code and cannot be changed here');
    }
    return phone;
  }

  /** Registers (or moves) an FCM token to this user. */
  notificationSettings(user: Pick<User, 'offersPush'>): NotificationSettingsDto {
    return { offers: user.offersPush, orderUpdates: true };
  }

  /** Offers and news pushes on or off. Order, payment, problem-report and referral-reward pushes are always sent. */
  async updateNotificationSettings(user: User, dto: UpdateNotificationSettingsDto): Promise<NotificationSettingsDto> {
    const updated = await this.prisma.user.update({ where: { id: user.id }, data: { offersPush: dto.offers }, select: { offersPush: true } });
    return this.notificationSettings(updated);
  }

  async registerDevice(user: User, dto: RegisterDeviceDto): Promise<void> {
    if (user.role === Role.DRIVER || dto.app === ClientApp.PARTNER) {
      throw AppError.forbidden('WRONG_APP', 'This account cannot register push devices for this app');
    }
    await this.prisma.device.upsert({
      where: { fcmToken: dto.fcmToken },
      create: { userId: user.id, fcmToken: dto.fcmToken, platform: dto.platform, app: dto.app, liveProgress: dto.liveProgress ?? false },
      update: { userId: user.id, platform: dto.platform, app: dto.app, liveProgress: dto.liveProgress ?? false, lastSeenAt: new Date() },
    });
  }

  async removeDevice(user: User, fcmToken: string): Promise<void> {
    // Signed out on that phone: its lock screen no longer follows this account's orders.
    await this.prisma.$transaction([
      this.prisma.orderLiveActivity.deleteMany({ where: { fcmToken, order: { customerId: user.id } } }),
      this.prisma.device.deleteMany({ where: { userId: user.id, fcmToken } }),
    ]);
  }

  /**
   * In-app account deletion (App Store guideline 5.1.1(v)).
   *
   * Erased: the account's name, phone numbers, email and sign-in; devices, notifications and the waiting list; the door
   * details of every saved address (house, building, street, landmark, map pin); on every order, the contact name and phone
   * and the door details and map pins of the pickup and delivery address copies, and the pickup instructions; every care,
   * problem-report and pickup photo (rows now, files from storage right after).
   *
   * Also erased: the raw Razorpay payload of every payment, which carries the payer's contact, email and card or UPI details.
   *
   * Kept, for accounting and tax records: the orders themselves (items, amounts, payments, refunds, dates) with only the
   * area, city and PIN code of each address, and problem reports' text. They stay linked to the (now empty) account row.
   *
   * [actorId] is who asked for it: the customer themselves in the app, or an administrator acting on a request
   * made by email or phone (for people who can no longer open the app).
   */
  async deleteAccount(user: User, actorId: string = user.id): Promise<void> {
    if (user.role !== Role.CUSTOMER) {
      throw AppError.forbidden('STAFF_ACCOUNT', 'Staff accounts are removed by an administrator');
    }
    const active = await this.prisma.order.count({
      where: { customerId: user.id, status: { notIn: TERMINAL } },
    });
    if (active > 0) {
      throw AppError.conflict(
        'ACTIVE_ORDERS',
        'You have orders in progress. Cancel them or wait until they are delivered.',
        { activeOrders: active },
      );
    }

    const photoKeys = [
      ...(await this.prisma.orderCarePhoto.findMany({ where: { userId: user.id }, select: { key: true } })),
      ...(await this.prisma.issuePhoto.findMany({ where: { userId: user.id }, select: { key: true } })),
      ...(await this.prisma.orderIntakePhoto.findMany({ where: { order: { customerId: user.id } }, select: { key: true } })),
      ...(await this.prisma.orderDeliveryPhoto.findMany({ where: { order: { customerId: user.id } }, select: { key: true } })),
    ].map((p) => p.key);

    const now = new Date();
    await this.prisma.$transaction([
      // Every saved address, including ones already removed: keep only the area, city and PIN code.
      this.prisma.address.updateMany({
        where: { userId: user.id },
        data: { houseNo: '', building: null, street: '', landmark: null, latitude: null, longitude: null, isPrimary: false },
      }),
      this.prisma.address.updateMany({ where: { userId: user.id, deletedAt: null }, data: { deletedAt: now } }),
      // The address copies on each order carry the contact name and phone too.
      this.prisma.$executeRaw`
        UPDATE orders SET
          pickup_address = ${ERASED_ADDRESS('pickup_address')},
          delivery_address = ${ERASED_ADDRESS('delivery_address')},
          pickup_latitude = NULL, pickup_longitude = NULL, delivery_latitude = NULL, delivery_longitude = NULL,
          instructions = NULL
        WHERE customer_id = ${user.id}::uuid`,
      // Razorpay's payload names the payer (contact, email, card or UPI id). Amounts, status and payment ids stay.
      this.prisma.payment.updateMany({ where: { order: { customerId: user.id } }, data: { raw: Prisma.DbNull } }),
      this.prisma.orderCarePhoto.deleteMany({ where: { userId: user.id } }),
      this.prisma.issuePhoto.deleteMany({ where: { userId: user.id } }),
      this.prisma.orderIntakePhoto.deleteMany({ where: { order: { customerId: user.id } } }),
      // Handover photos show their door.
      this.prisma.orderDeliveryPhoto.deleteMany({ where: { order: { customerId: user.id } } }),
      this.prisma.orderIssue.updateMany({ where: { customerId: user.id }, data: { photoUrls: [] } }),
      this.prisma.orderLiveActivity.deleteMany({ where: { order: { customerId: user.id } } }),
      this.prisma.device.deleteMany({ where: { userId: user.id } }),
      this.prisma.pushDelivery.deleteMany({ where: { userId: user.id } }),
      // Where they live and how to reach them: nothing to keep once the account is gone.
      this.prisma.areaInterest.deleteMany({ where: { userId: user.id } }),
      this.prisma.notification.deleteMany({ where: { userId: user.id } }),
      this.prisma.user.update({
        where: { id: user.id },
        data: {
          phone: `deleted:${user.id}`,
          contactPhone: null,
          firebaseUid: null,
          name: null,
          email: null,
          isActive: false,
          deletedAt: now,
        },
      }),
      this.prisma.auditLog.create({
        data: { actorId, action: 'account.deleted', entity: 'user', entityId: user.id, data: { photosDeleted: photoKeys.length } },
      }),
    ]);

    // The rows are gone, so nothing links to the files any more. A failure here leaves orphaned files, not personal data
    // in the app; it is logged for staff to clear by hand.
    if (photoKeys.length) {
      await this.storage.remove(photoKeys).catch((err: unknown) => {
        this.logger.error(`Could not delete ${photoKeys.length} photo(s) of deleted account ${user.id}: ${String(err)}`);
      });
    }

    if (this.firebase.auth && user.firebaseUid && !user.firebaseUid.startsWith('dev-')) {
      await this.firebase.auth.deleteUser(user.firebaseUid).catch((err: unknown) => {
        this.logger.warn(`Could not delete Firebase user ${user.firebaseUid}: ${String(err)}`);
      });
    }
  }
}
