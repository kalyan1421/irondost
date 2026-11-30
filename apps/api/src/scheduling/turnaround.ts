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

/** What a basket's services decide: how long they take, and whether they can be done Express. */
export interface BasketCategory {
  turnaroundHours: number | null;
  expressAllowed: boolean;
}

const BASKET_CATEGORY = { turnaroundHours: true, expressAllowed: true } as const;

/** What the turnaround lookups need: categories by id, or the categories of catalogue items. */
export interface TurnaroundReader {
  catalogCategory: {
    findMany(args: { where: { id: { in: string[] } }; select: typeof BASKET_CATEGORY }): Promise<BasketCategory[]>;
  };
  catalogItem: {
    findMany(args: {
      where: { id: { in: string[] } };
      select: { category: { select: typeof BASKET_CATEGORY } };
    }): Promise<{ category: BasketCategory }[]>;
  };
}

/** The categories of a basket given as category ids (unknown ids are ignored). */
export async function categoriesForIds(db: TurnaroundReader, categoryIds: readonly string[]): Promise<BasketCategory[]> {
  if (!categoryIds.length) return [];
  return db.catalogCategory.findMany({ where: { id: { in: [...new Set(categoryIds)] } }, select: BASKET_CATEGORY });
}

/** The categories behind a basket given as catalogue item ids (one entry per item). */
export async function categoriesForItems(db: TurnaroundReader, catalogItemIds: readonly string[]): Promise<BasketCategory[]> {
  if (!catalogItemIds.length) return [];
  const rows = await db.catalogItem.findMany({
    where: { id: { in: [...new Set(catalogItemIds)] } },
    select: { category: { select: BASKET_CATEGORY } },
  });
  return rows.map((r) => r.category);
}

/** The turnaround for a basket given as category ids (unknown ids are ignored; none known = the default). */
export async function turnaroundForCategories(db: TurnaroundReader, categoryIds: readonly string[], defaultHours: number): Promise<number> {
  return orderTurnaround(await categoriesForIds(db, categoryIds), defaultHours);
}

/** The turnaround for a basket given as catalogue item ids. */
export async function turnaroundForItems(db: TurnaroundReader, catalogItemIds: readonly string[], defaultHours: number): Promise<number> {
  return orderTurnaround(await categoriesForItems(db, catalogItemIds), defaultHours);
}
