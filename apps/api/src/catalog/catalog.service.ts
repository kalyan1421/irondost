import { Injectable } from '@nestjs/common';
import { AppError } from '../common/errors.js';
import type { CatalogCategory, CatalogItem } from '../generated/prisma/client.js';
import { PrismaService } from '../prisma/prisma.service.js';
import type { CreateCategoryDto, CreateItemDto, UpdateCategoryDto, UpdateItemDto } from './catalog.dto.js';

type CategoryWithItems = CatalogCategory & { items: CatalogItem[] };

/** How long the public catalogue is served from memory. Any admin catalogue write clears it at once. */
export const CATALOG_CACHE_MS = 60_000;

@Injectable()
export class CatalogService {
  /** The public (active-only) catalogue. The promise is kept, so reads that arrive together share one query. */
  private publicCache: { at: number; value: Promise<CategoryWithItems[]> } | null = null;

  constructor(private readonly prisma: PrismaService) {}

  /**
   * Categories with their items. `activeOnly` hides inactive categories and items (customer view) and is served from a
   * 60 s cache; the admin view always reads the database. Prices at quote and booking time never use this cache.
   */
  list(activeOnly: boolean): Promise<CategoryWithItems[]> {
    if (!activeOnly) return this.read(false);
    const now = Date.now();
    if (!this.publicCache || now - this.publicCache.at >= CATALOG_CACHE_MS) {
      const entry = { at: now, value: this.read(true) };
      this.publicCache = entry;
      entry.value.catch(() => {
        if (this.publicCache === entry) this.publicCache = null;
      });
    }
    return this.publicCache.value;
  }

  /** Forget the cached public catalogue: after any admin catalogue write (or a test that wrote rows directly). */
  clearCache(): void {
    this.publicCache = null;
  }

  private read(activeOnly: boolean): Promise<CategoryWithItems[]> {
    return this.prisma.catalogCategory.findMany({
      where: activeOnly ? { isActive: true } : {},
      orderBy: [{ sortOrder: 'asc' }, { name: 'asc' }],
      include: {
        items: {
          where: activeOnly ? { isActive: true } : {},
          orderBy: [{ sortOrder: 'asc' }, { name: 'asc' }],
        },
      },
    });
  }

  createCategory(dto: CreateCategoryDto): Promise<CatalogCategory> {
    return this.write(() => this.prisma.catalogCategory.create({ data: dto }));
  }

  updateCategory(id: string, dto: UpdateCategoryDto): Promise<CatalogCategory> {
    return this.write(() => this.prisma.catalogCategory.update({ where: { id }, data: dto }));
  }

  /** Only empty categories can be deleted; otherwise deactivate them. */
  async deleteCategory(id: string): Promise<void> {
    const items = await this.prisma.catalogItem.count({ where: { categoryId: id } });
    if (items > 0) {
      throw AppError.conflict('CATEGORY_NOT_EMPTY', 'Move or delete its items first, or deactivate it');
    }
    await this.write(() => this.prisma.catalogCategory.delete({ where: { id } }));
  }

  async createItem(dto: CreateItemDto): Promise<CatalogItem> {
    this.checkOfferPrice(dto.pricePaise, dto.offerPricePaise);
    return this.write(() => this.prisma.catalogItem.create({ data: dto }));
  }

  async updateItem(id: string, dto: UpdateItemDto): Promise<CatalogItem> {
    const current = await this.prisma.catalogItem.findUnique({ where: { id } });
    if (!current) throw AppError.notFound('Item');
    const offer = dto.offerPricePaise === undefined ? current.offerPricePaise : dto.offerPricePaise;
    this.checkOfferPrice(dto.pricePaise ?? current.pricePaise, offer);
    return this.write(() => this.prisma.catalogItem.update({ where: { id }, data: dto }));
  }

  /** Items used in past orders are deactivated rather than deleted. */
  async deleteItem(id: string): Promise<{ deleted: boolean }> {
    const used = await this.prisma.orderItem.count({ where: { catalogItemId: id } });
    if (used > 0) {
      await this.write(() => this.prisma.catalogItem.update({ where: { id }, data: { isActive: false } }));
      return { deleted: false };
    }
    await this.write(() => this.prisma.catalogItem.delete({ where: { id } }));
    return { deleted: true };
  }

  /** Runs a catalogue write with the public cache cleared before and after it, so no read made during the write is kept. */
  private async write<T>(op: () => Promise<T>): Promise<T> {
    this.clearCache();
    try {
      return await op();
    } finally {
      this.clearCache();
    }
  }

  private checkOfferPrice(price: number, offer: number | null | undefined): void {
    if (offer != null && offer >= price) {
      throw AppError.badRequest('INVALID_OFFER_PRICE', 'Offer price must be lower than the price');
    }
  }
}
