import { fromDbDate, slotStart } from '../common/time.js';
import type { TimeSlot } from '../generated/prisma/enums.js';

/**
 * An order's turnaround: the slowest service in the basket. A category without its own value follows the business-wide
 * minimum. An empty basket gets the business-wide minimum.
 */
export function orderTurnaround(categories: readonly { turnaroundHours: number | null }[], defaultHours: number): number {
  if (categories.length === 0) return defaultHours;
  return Math.max(...categories.map((c) => c.turnaroundHours ?? defaultHours));
}

/** True when the booked delivery starts sooner after the pickup than the order's turnaround allows (old orders: never). */
export function deliveryTooSoon(o: {
  turnaroundHours: number | null;
  pickupDate: Date;
  pickupSlot: TimeSlot;
  deliveryDate: Date;
  deliverySlot: TimeSlot;
}): boolean {
  if (o.turnaroundHours === null) return false;
  const earliest = slotStart(fromDbDate(o.pickupDate), o.pickupSlot).getTime() + o.turnaroundHours * 3_600_000;
  return slotStart(fromDbDate(o.deliveryDate), o.deliverySlot).getTime() < earliest;
}

/** What the turnaround lookups need: categories by id, or the categories of catalogue items. */
export interface TurnaroundReader {
  catalogCategory: {
    findMany(args: { where: { id: { in: string[] } }; select: { turnaroundHours: true } }): Promise<{ turnaroundHours: number | null }[]>;
  };
  catalogItem: {
    findMany(args: {
      where: { id: { in: string[] } };
      select: { category: { select: { turnaroundHours: true } } };
    }): Promise<{ category: { turnaroundHours: number | null } }[]>;
  };
}

/** The turnaround for a basket given as category ids (unknown ids are ignored; none known = the default). */
export async function turnaroundForCategories(db: TurnaroundReader, categoryIds: readonly string[], defaultHours: number): Promise<number> {
  if (!categoryIds.length) return defaultHours;
  const rows = await db.catalogCategory.findMany({ where: { id: { in: [...new Set(categoryIds)] } }, select: { turnaroundHours: true } });
  return orderTurnaround(rows, defaultHours);
}

/** The turnaround for a basket given as catalogue item ids. */
export async function turnaroundForItems(db: TurnaroundReader, catalogItemIds: readonly string[], defaultHours: number): Promise<number> {
  if (!catalogItemIds.length) return defaultHours;
  const rows = await db.catalogItem.findMany({
    where: { id: { in: [...new Set(catalogItemIds)] } },
    select: { category: { select: { turnaroundHours: true } } },
  });
  return orderTurnaround(rows.map((r) => r.category), defaultHours);
}
