import { rupees } from '../common/money.js';
import { addDays, istDate, istInstant, istTimestamp } from '../common/time.js';

/** The welcome code the reminders may name, and only while it can really be used. */
export const WELCOME_CODE = 'FIRST50';

/** Days after joining (IST calendar days) that a customer who has not ordered is reminded. */
export const FIRST_ORDER_DAYS = [1, 3] as const;
export type FirstOrderDay = (typeof FIRST_ORDER_DAYS)[number];

/** Reminders go out in this part of the day only [start, end), IST, however late a job runs. */
const SEND_HOURS = [11, 20] as const;

export interface WelcomeOffer {
  code: string;
  discountPaise: number;
  minOrderPaise: number;
}

export function isReminderHour(now: Date): boolean {
  const hour = Number(istTimestamp(now).slice(11, 13));
  return hour >= SEND_HOURS[0] && hour < SEND_HOURS[1];
}

/** The instants [from, to) in which a customer joined to be `day` calendar days in today (IST). */
export function joinedWindow(day: FirstOrderDay, now: Date): { from: Date; to: Date } {
  const joined = addDays(istDate(now), -day);
  return { from: istInstant(joined, 0), to: istInstant(addDays(joined, 1), 0) };
}

/** The words of each reminder. Without a usable welcome offer they promise no discount. */
export function firstOrderCopy(day: FirstOrderDay, offer: WelcomeOffer | null): { title: string; body: string } {
  const off = offer && rupees(offer.discountPaise);
  const minimum = offer && offer.minOrderPaise > 0 ? ` of ${rupees(offer.minOrderPaise)} or more` : '';
  if (day === 1) {
    return offer
      ? { title: `${off} off your first order`, body: `Use ${offer.code} on an order${minimum}. We pick up from your door, iron and bring it back.` }
      : { title: 'Book your first pickup', body: 'Choose your clothes and a time. We pick up from your door, iron and bring them back.' };
  }
  return {
    title: 'Clothes waiting to be ironed?',
    body: offer
      ? `Book a pickup in the IronDost app. ${offer.code} takes ${off} off your first order${minimum}.`
      : 'Book a pickup in the IronDost app. It takes a few taps.',
  };
}
