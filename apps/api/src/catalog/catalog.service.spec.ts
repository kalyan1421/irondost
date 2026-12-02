import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import type { PrismaService } from '../prisma/prisma.service.js';
import { CATALOG_CACHE_MS, CatalogService } from './catalog.service.js';

function fakePrisma() {
  const findMany = vi.fn(async () => [{ id: 'c1', items: [] }]);
  const prisma = {
    catalogCategory: { findMany, create: vi.fn(async () => ({ id: 'c2' })), update: vi.fn(async () => ({ id: 'c1' })), delete: vi.fn() },
    catalogItem: {
      count: vi.fn(async () => 0),
      findUnique: vi.fn(async () => ({ id: 'i1', pricePaise: 1000, offerPricePaise: null })),
      create: vi.fn(async () => ({ id: 'i2' })),
      update: vi.fn(async () => ({ id: 'i1' })),
      delete: vi.fn(),
    },
    orderItem: { count: vi.fn(async () => 0) },
  };
  return { prisma: prisma as unknown as PrismaService, findMany };
}

describe('CatalogService public catalogue cache', () => {
  beforeEach(() => vi.useFakeTimers({ toFake: ['Date'] }));
  afterEach(() => vi.useRealTimers());

  it('reads the public catalogue once a minute, sharing reads that arrive together', async () => {
    const { prisma, findMany } = fakePrisma();
    const catalog = new CatalogService(prisma);
    await Promise.all([catalog.list(true), catalog.list(true)]);
    vi.advanceTimersByTime(CATALOG_CACHE_MS - 1);
    await catalog.list(true);
    expect(findMany).toHaveBeenCalledTimes(1);
    vi.advanceTimersByTime(1);
    await catalog.list(true);
    expect(findMany).toHaveBeenCalledTimes(2);
  });

  it('never caches the admin view', async () => {
    const { prisma, findMany } = fakePrisma();
    const catalog = new CatalogService(prisma);
    await catalog.list(false);
    await catalog.list(false);
    expect(findMany).toHaveBeenCalledTimes(2);
  });

  it.each([
    ['createCategory', (c: CatalogService) => c.createCategory({ name: 'New' } as never)],
    ['updateCategory', (c: CatalogService) => c.updateCategory('c1', { name: 'X' } as never)],
    ['deleteCategory', (c: CatalogService) => c.deleteCategory('c1')],
    ['createItem', (c: CatalogService) => c.createItem({ categoryId: 'c1', name: 'Kurta', pricePaise: 2000 } as never)],
    ['updateItem', (c: CatalogService) => c.updateItem('i1', { pricePaise: 1200 } as never)],
    ['deleteItem', (c: CatalogService) => c.deleteItem('i1')],
  ])('reads again right after %s', async (_name, write) => {
    const { prisma, findMany } = fakePrisma();
    const catalog = new CatalogService(prisma);
    await catalog.list(true);
    await write(catalog);
    await catalog.list(true);
    expect(findMany).toHaveBeenCalledTimes(2);
  });
});
