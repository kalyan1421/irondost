import { CashHandoverStatus } from '../generated/prisma/enums.js';

/** The total a handover covers: the cash payments added up (integer paise). */
export function sumPaise(payments: readonly { amountPaise: number }[]): number {
  return payments.reduce((sum, p) => sum + p.amountPaise, 0);
}

/**
 * A partner holding more cash than the soft cap is asked to hand it over. 0 turns the cap off. Holding exactly the cap is
 * still within it. It is a warning: nothing is blocked.
 */
export function overCap(cashHeldPaise: number, softCapPaise: number): boolean {
  return softCapPaise > 0 && cashHeldPaise > softCapPaise;
}

/** Staff counted the cash: the same figure is RECEIVED, anything else DISPUTED (both figures are kept). */
export function handoverOutcome(amountPaise: number, receivedAmountPaise: number): CashHandoverStatus {
  return receivedAmountPaise === amountPaise ? CashHandoverStatus.RECEIVED : CashHandoverStatus.DISPUTED;
}

/** What the partner is told when the shop decides. */
export function handoverDecidedCopy(
  status: CashHandoverStatus,
  amount: string,
  received: string,
  day: string,
): { title: string; body: string } {
  return status === CashHandoverStatus.RECEIVED
    ? { title: 'Cash received', body: `The shop received the ${amount} you handed over on ${day}. Thank you.` }
    : {
        title: 'Cash handover: please check',
        body: `The shop counted ${received}, not the ${amount} you handed over on ${day}. Please talk to the shop.`,
      };
}
