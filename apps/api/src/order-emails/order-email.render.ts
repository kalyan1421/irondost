import { rupees } from '../common/money.js';
import { fromDbDate } from '../common/time.js';
import { PaymentMethod, type TimeSlot } from '../generated/prisma/enums.js';
import { slotLabel } from '../scheduling/schedule-rules.js';

/** The order as the email needs it: what the job loads with its customer, items and slots. */
export interface OrderEmailOrder {
  id: string;
  orderNumber: string;
  createdAt: Date;
  paymentMethod: PaymentMethod;
  totalPaise: number;
  isExpress: boolean;
  pickupDate: Date;
  pickupSlot: TimeSlot;
  deliveryDate: Date;
  deliverySlot: TimeSlot;
  /** The address snapshot stored on the order (see addressSnapshot in orders.service). */
  pickupAddress: unknown;
  instructions: string | null;
  careNote: string | null;
  customer: { name: string | null; phone: string | null; contactPhone: string | null };
  items: { name: string; quantity: number; lineTotalPaise: number; catalogItem: { category: { name: string } } | null }[];
}

export interface RenderedOrderEmail {
  subject: string;
  html: string;
  text: string;
}

/** The placeholders an admin can use in the subject. */
export const SUBJECT_PLACEHOLDERS = ['orderNumber', 'total', 'customerName', 'area', 'pickupSlot'] as const;

const placedFormat = new Intl.DateTimeFormat('en-IN', {
  timeZone: 'Asia/Kolkata',
  day: 'numeric',
  month: 'short',
  year: 'numeric',
  hour: 'numeric',
  minute: '2-digit',
  hour12: true,
});
// @db.Date values are midnight UTC; read them in UTC so the calendar day does not shift.
const dayFormat = new Intl.DateTimeFormat('en-IN', { timeZone: 'UTC', weekday: 'short', day: 'numeric', month: 'short' });

/** Escapes text typed by a customer (or anyone) before it goes into the HTML body. */
export function escapeHtml(value: string): string {
  return value.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;').replace(/'/g, '&#39;');
}

/** Replaces the known {placeholders}; anything else in braces stays as typed. Line breaks are removed (it is a header). */
export function renderSubject(template: string, values: Record<(typeof SUBJECT_PLACEHOLDERS)[number], string>): string {
  const known = values as Record<string, string>;
  return template
    .replace(/\{(\w+)\}/g, (match, key: string) => (Object.hasOwn(known, key) ? known[key] : match))
    .replace(/[\r\n]+/g, ' ')
    .trim();
}

interface AddressParts {
  houseNo?: string | null;
  building?: string | null;
  street?: string | null;
  area?: string | null;
  landmark?: string | null;
  city?: string | null;
  pincode?: string | null;
  contactName?: string | null;
  contactPhone?: string | null;
}

function addressOf(snapshot: unknown): AddressParts {
  return snapshot && typeof snapshot === 'object' ? (snapshot as AddressParts) : {};
}

const clean = (v: string | null | undefined): string => (v ?? '').trim();

function slotText(date: Date, slot: TimeSlot): string {
  return `${dayFormat.format(new Date(`${fromDbDate(date)}T00:00:00.000Z`))}, ${slotLabel(slot)}`;
}

/** The new-order email for the team: subject, a one-column HTML body (inline styles only) and the same facts as text. */
export function renderOrderEmail(order: OrderEmailOrder, subjectTemplate: string, adminUrl: string): RenderedOrderEmail {
  const address = addressOf(order.pickupAddress);
  const customerName = clean(address.contactName) || clean(order.customer.name) || 'Customer';
  const phone = clean(address.contactPhone) || clean(order.customer.phone) || clean(order.customer.contactPhone) || 'not given';
  const area = clean(address.area) || clean(address.city);
  const total = rupees(order.totalPaise);
  const pickup = slotText(order.pickupDate, order.pickupSlot);
  const delivery = slotText(order.deliveryDate, order.deliverySlot);
  const placedAt = `${placedFormat.format(order.createdAt)} IST`;
  const payment = order.paymentMethod === PaymentMethod.ONLINE ? 'Online' : 'Cash';
  const addressLines = [
    [clean(address.houseNo), clean(address.building)].filter(Boolean).join(', '),
    clean(address.street),
    clean(address.landmark) ? `Near ${clean(address.landmark)}` : '',
    [area, clean(address.pincode)].filter(Boolean).join(' '),
  ].filter(Boolean);
  const items = order.items.map((i) => ({
    service: clean(i.catalogItem?.category.name) || '-',
    name: i.name,
    quantity: i.quantity,
    total: rupees(i.lineTotalPaise),
  }));
  const pickupNote = clean(order.instructions);
  const careNote = clean(order.careNote);
  const link = adminUrl ? `${adminUrl}/orders/${order.id}` : '';

  const subject = renderSubject(subjectTemplate, { orderNumber: order.orderNumber, total, customerName, area, pickupSlot: pickup });

  const text = [
    `New order ${order.orderNumber}`,
    `Placed: ${placedAt}`,
    `Payment: ${payment}`,
    `Total: ${total}`,
    ...(order.isExpress ? ['Express: yes'] : []),
    '',
    `Customer: ${customerName}`,
    `Phone: ${phone}`,
    '',
    'Pickup address:',
    ...addressLines.map((l) => `  ${l}`),
    `Pickup: ${pickup}`,
    `Delivery: ${delivery}`,
    '',
    'Items:',
    ...items.map((i) => `  ${i.service} · ${i.name} × ${i.quantity} = ${i.total}`),
    ...(pickupNote ? ['', `Pickup note: ${pickupNote}`] : []),
    ...(careNote ? ['', `Care note: ${careNote}`] : []),
    ...(link ? ['', `Open in admin: ${link}`] : []),
  ].join('\n');

  const e = escapeHtml;
  const row = (label: string, value: string) =>
    `<tr><td style="padding:4px 12px 4px 0;color:#666;vertical-align:top;white-space:nowrap">${e(label)}</td><td style="padding:4px 0;color:#111">${value}</td></tr>`;
  const heading = (label: string) => `<h2 style="font-size:15px;margin:24px 0 8px;color:#111">${e(label)}</h2>`;
  const note = (label: string, value: string) =>
    `${heading(label)}<p style="margin:0;padding:10px 12px;background:#f6f6f6;border-radius:6px;color:#111;white-space:pre-wrap">${e(value)}</p>`;
  const itemRows = items
    .map(
      (i) =>
        `<tr><td style="padding:6px 8px 6px 0;border-top:1px solid #eee;color:#666">${e(i.service)}</td>` +
        `<td style="padding:6px 8px;border-top:1px solid #eee;color:#111">${e(i.name)}</td>` +
        `<td style="padding:6px 8px;border-top:1px solid #eee;color:#111;text-align:right">${i.quantity}</td>` +
        `<td style="padding:6px 0 6px 8px;border-top:1px solid #eee;color:#111;text-align:right">${e(i.total)}</td></tr>`,
    )
    .join('');

  const html = [
    '<!doctype html><html><body style="margin:0;padding:0;background:#ffffff">',
    '<div style="max-width:560px;margin:0 auto;padding:24px 16px;font-family:Arial,Helvetica,sans-serif;font-size:14px;line-height:1.5;color:#111">',
    `<h1 style="font-size:20px;margin:0 0 16px">New order ${e(order.orderNumber)}</h1>`,
    '<table role="presentation" style="border-collapse:collapse">',
    row('Placed', e(placedAt)),
    row('Payment', e(payment)),
    row('Total', `<strong>${e(total)}</strong>`),
    ...(order.isExpress ? [row('Express', '<strong style="color:#b45309">Yes</strong>')] : []),
    '</table>',
    heading('Customer'),
    '<table role="presentation" style="border-collapse:collapse">',
    row('Name', e(customerName)),
    row('Phone', e(phone)),
    '</table>',
    heading('Pickup and delivery'),
    '<table role="presentation" style="border-collapse:collapse">',
    row('Address', addressLines.map(e).join('<br>')),
    row('Pickup', e(pickup)),
    row('Delivery', e(delivery)),
    '</table>',
    heading('Items'),
    '<table role="presentation" style="border-collapse:collapse;width:100%">',
    '<tr><th style="text-align:left;padding:0 8px 6px 0;color:#666;font-weight:normal">Service</th><th style="text-align:left;padding:0 8px 6px;color:#666;font-weight:normal">Item</th><th style="text-align:right;padding:0 8px 6px;color:#666;font-weight:normal">Qty</th><th style="text-align:right;padding:0 0 6px 8px;color:#666;font-weight:normal">Total</th></tr>',
    itemRows,
    '</table>',
    ...(pickupNote ? [note('Pickup note', pickupNote)] : []),
    ...(careNote ? [note('Care note', careNote)] : []),
    ...(link
      ? [
          `<p style="margin:28px 0 0"><a href="${e(link)}" style="display:inline-block;padding:10px 18px;background:#111;color:#ffffff;text-decoration:none;border-radius:6px">Open in admin</a></p>`,
        ]
      : []),
    '<p style="margin:28px 0 0;color:#999;font-size:12px">Sent by IronDost for every new order. Change who gets it in admin Settings.</p>',
    '</div></body></html>',
  ].join('');

  return { subject, html, text };
}
