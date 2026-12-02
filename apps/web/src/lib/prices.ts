/**
 * The rate card, read at build time from the catalogue the API seeds from:
 * apps/api/prisma/catalogue/2026-12-rate-card.json (approved 30 November 2026). Change prices there, not here, and
 * update `pricesUpdated` the same day.
 * Amounts are whole rupees. `offer` is the current offer price, shown with the regular price struck through.
 * Order is display order, as in the app (the catalogue's sortOrder): Wash & Fold, Dry Cleaning, Wash & Iron,
 * Home & Bulky, Ironing.
 *
 * Every price a page quotes goes through priceItem / priceNow / priceCategory, which throw when the item is not in
 * the catalogue. The pages are rendered at build time, so a renamed or removed item fails the build instead of
 * publishing "₹0".
 */
import rateCard from "../../../api/prisma/catalogue/2026-12-rate-card.json";

export type PriceItem = { name: string; unit: string; price: number; offer: number | null };
export type PriceCategory = { name: string; slug: string; items: PriceItem[] };

type CatalogueItem = { name: string; price: number; unit?: string; offer?: number | null };
type Catalogue = { categories: { slug: string; name: string; sortOrder?: number; items: CatalogueItem[] }[] };

export const pricesUpdated = "2026-11-30";

function isPrice(n: unknown): n is number {
  return typeof n === "number" && Number.isFinite(n) && n > 0;
}

/** The rate card as the site shows it. Throws on a missing or non-positive price. */
export function buildPriceList(catalogue: Catalogue): PriceCategory[] {
  if (!catalogue.categories?.length) throw new Error("Rate card: the catalogue has no categories.");
  return [...catalogue.categories]
    .sort((a, b) => (a.sortOrder ?? 0) - (b.sortOrder ?? 0))
    .map((c) => ({
      name: c.name,
      slug: c.slug,
      items: c.items.map((i) => {
        if (!isPrice(i.price)) throw new Error(`Rate card: "${i.name}" in ${c.slug} has no valid price (${String(i.price)}).`);
        if (i.offer != null && !isPrice(i.offer)) throw new Error(`Rate card: "${i.name}" in ${c.slug} has an invalid offer.`);
        return { name: i.name, unit: i.unit ?? "PIECE", price: i.price, offer: i.offer ?? null };
      }),
    }));
}

export const priceList: PriceCategory[] = buildPriceList(rateCard as Catalogue);

/** A category of the rate card; throws (failing the build) when it is not there. */
export function priceCategory(slug: string, list: PriceCategory[] = priceList): PriceCategory {
  const category = list.find((c) => c.slug === slug);
  if (!category) throw new Error(`Rate card: no category "${slug}". Update the page or apps/api/prisma/catalogue.`);
  return category;
}

/** The first item in `category` whose name starts with `name` (any case); throws (failing the build) when none does. */
export function priceItem(category: string, name: string, list: PriceCategory[] = priceList): PriceItem {
  const item = priceCategory(category, list).items.find((i) => i.name.toLowerCase().startsWith(name.toLowerCase()));
  if (!item) throw new Error(`Rate card: no item starting "${name}" in ${category}. Update the page or apps/api/prisma/catalogue.`);
  return item;
}

/** What the customer pays now: the offer price when there is one. */
export const currentPrice = (i: PriceItem): number => i.offer ?? i.price;

/** The current price of an item the page quotes by name; throws when it is missing. */
export const priceNow = (category: string, name: string): number => currentPrice(priceItem(category, name));
