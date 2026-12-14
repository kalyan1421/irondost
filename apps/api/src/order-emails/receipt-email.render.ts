import { rupees } from '../common/money.js';
import { PaymentProvider } from '../generated/prisma/enums.js';
import { escapeHtml, type RenderedOrderEmail } from './order-email.render.js';

export interface ReceiptEmailInput {
  customerName: string | null;
  orderNumber: string;
  provider: PaymentProvider;
  amountPaise: number;
  /** When the money was confirmed. */
  paidAt: Date;
  totalPaise: number;
  /** What the order has paid in all, this payment included. */
  paidPaise: number;
}

const METHOD: Record<PaymentProvider, string> = {
  [PaymentProvider.RAZORPAY]: 'Online (UPI, card or net banking)',
  [PaymentProvider.CASH]: 'Cash',
  [PaymentProvider.UPI_SHOP]: 'UPI to the shop',
};

const paidFormat = new Intl.DateTimeFormat('en-IN', {
  timeZone: 'Asia/Kolkata',
  day: 'numeric',
  month: 'short',
  year: 'numeric',
  hour: 'numeric',
  minute: '2-digit',
  hour12: true,
});

/** The payment receipt emailed to the customer (their name and our order number only; no phone number or address). */
export function renderReceiptEmail(r: ReceiptEmailInput): RenderedOrderEmail {
  const greeting = r.customerName?.trim() ? `Hi ${r.customerName.trim()},` : 'Hi,';
  const left = Math.max(0, r.totalPaise - r.paidPaise);
  const lines = [
    `Payment received: ${rupees(r.amountPaise)}`,
    `Order: ${r.orderNumber}`,
    `Paid by: ${METHOD[r.provider]}`,
    `On: ${paidFormat.format(r.paidAt)}`,
    left > 0 ? `Still to pay: ${rupees(left)}` : 'Nothing more to pay for this order.',
  ];
  const text = [greeting, '', `Thank you. We received your payment for order ${r.orderNumber}.`, '', ...lines, '', 'IronDost'].join('\n');
  const rows = lines
    .map((l) => {
      const [label, ...rest] = l.split(': ');
      return rest.length ? `<tr><td style="padding:4px 12px 4px 0;color:#555">${escapeHtml(label)}</td><td style="padding:4px 0"><strong>${escapeHtml(rest.join(': '))}</strong></td></tr>` : `<tr><td colspan="2" style="padding:4px 0">${escapeHtml(l)}</td></tr>`;
    })
    .join('');
  const html =
    `<div style="font-family:Arial,sans-serif;font-size:15px;color:#111">` +
    `<p>${escapeHtml(greeting)}</p><p>Thank you. We received your payment for order ${escapeHtml(r.orderNumber)}.</p>` +
    `<table style="border-collapse:collapse">${rows}</table><p style="color:#555">IronDost</p></div>`;
  return { subject: `Payment received ${rupees(r.amountPaise)} for order ${r.orderNumber}`, html, text };
}
