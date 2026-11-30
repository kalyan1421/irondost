/**
 * Express (next-day) orders. A basket can be Express only when Express is switched on and every service in it allows it
 * (laundry and ironing; never dry cleaning or home items). An Express order is due back `expressTurnaroundHours` after
 * pickup and carries an Express charge: `expressSurchargePercent` of the items subtotal (before any coupon), at least
 * `expressMinFeePaise`. All money is integer paise.
 */

/** How the Express charge is worked out. */
export interface ExpressRule {
  surchargePercent: number;
  minFeePaise: number;
}

export interface ExpressSettings {
  expressEnabled: boolean;
  expressTurnaroundHours: number;
  expressSurchargePercent: number;
  expressMinFeePaise: number;
}

/** The Express charge on an items subtotal: max(minimum, round(subtotal × percent / 100)). */
export function expressFee(subtotalPaise: number, rule: ExpressRule): number {
  return Math.max(rule.minFeePaise, Math.round((subtotalPaise * rule.surchargePercent) / 100));
}

export function expressRuleOf(s: Pick<ExpressSettings, 'expressSurchargePercent' | 'expressMinFeePaise'>): ExpressRule {
  return { surchargePercent: s.expressSurchargePercent, minFeePaise: s.expressMinFeePaise };
}

/** Express is offered for a basket only when it is switched on and every category in the (non-empty) basket allows it. */
export function expressAvailable(
  s: Pick<ExpressSettings, 'expressEnabled'>,
  categories: readonly { expressAllowed: boolean }[],
): boolean {
  return s.expressEnabled && categories.length > 0 && categories.every((c) => c.expressAllowed);
}

export const EXPRESS_NOT_AVAILABLE_MESSAGE = 'Express is not available for these items';

/**
 * The Express charge inside a price request. It is not stored separately: the total always is
 * subtotal − discount + travel charge + Express charge, so it is what is left of the new total.
 */
export function adjustmentExpressFeePaise(a: {
  newTotalPaise: number;
  subtotalPaise: number;
  discountPaise: number;
  deliveryFeePaise: number;
}): number {
  return Math.max(0, a.newTotalPaise - a.subtotalPaise + a.discountPaise - a.deliveryFeePaise);
}
