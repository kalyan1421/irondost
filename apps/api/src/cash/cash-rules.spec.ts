import { CashHandoverStatus } from '../generated/prisma/enums.js';
import { handoverDecidedCopy, handoverOutcome, sumPaise } from './cash-rules.js';

describe('cash handover rules', () => {
  it('adds up the cash payments in paise', () => {
    expect(sumPaise([])).toBe(0);
    expect(sumPaise([{ amountPaise: 10350 }, { amountPaise: 6000 }, { amountPaise: 1 }])).toBe(16351);
  });

  it('marks a matching count received and any other count disputed', () => {
    expect(handoverOutcome(16350, 16350)).toBe(CashHandoverStatus.RECEIVED);
    expect(handoverOutcome(16350, 16000)).toBe(CashHandoverStatus.DISPUTED);
    expect(handoverOutcome(16350, 17000)).toBe(CashHandoverStatus.DISPUTED);
    expect(handoverOutcome(16350, 0)).toBe(CashHandoverStatus.DISPUTED);
  });

  it('tells the partner what the shop decided, with both figures on a dispute', () => {
    expect(handoverDecidedCopy(CashHandoverStatus.RECEIVED, '₹163.50', '₹163.50', '6 Dec').body).toContain('received the ₹163.50');
    const disputed = handoverDecidedCopy(CashHandoverStatus.DISPUTED, '₹163.50', '₹160', '6 Dec');
    expect(disputed.body).toContain('₹160');
    expect(disputed.body).toContain('₹163.50');
  });
});
