"use client";

import { keepPreviousData, useQuery, useQueryClient } from "@tanstack/react-query";
import { Camera, Loader2, Minus, Plus, RotateCw, Trash2, X } from "lucide-react";
import { useEffect, useRef, useState } from "react";
import { useI18n } from "@/i18n/i18n-provider";
import { keys, partnerApi } from "@/lib/api/partner-api";
import type { DriverOrder, ItemUnit, OrderItem } from "@/lib/api/types";
import { describeError } from "@/lib/errors";
import { rupees } from "@/lib/format";
import { pendingRequest } from "@/lib/jobs";
import { Banner, Button, Card, cx, Sheet, Spinner } from "./ui";

/** The most photos one pickup keeps (the API's limit too). */
export const MAX_PICKUP_PHOTOS = 5;

/**
 * Phone cameras take 5–15 MB photos; the API takes up to 8 MB and keeps at most ~1600 px. Scaling down to 2000 px as a
 * JPEG first makes the upload small and quick on mobile data. Falls back to the original file where the browser cannot.
 */
export async function shrinkPhoto(file: Blob, maxSide = 2000): Promise<Blob> {
  if (typeof createImageBitmap !== "function" || typeof document === "undefined") return file;
  try {
    const bitmap = await createImageBitmap(file);
    const scale = Math.min(1, maxSide / Math.max(bitmap.width, bitmap.height));
    if (scale === 1 && file.size <= 3 * 1024 * 1024) {
      bitmap.close();
      return file;
    }
    const canvas = document.createElement("canvas");
    canvas.width = Math.round(bitmap.width * scale);
    canvas.height = Math.round(bitmap.height * scale);
    const ctx = canvas.getContext("2d");
    if (!ctx) {
      bitmap.close();
      return file;
    }
    ctx.drawImage(bitmap, 0, 0, canvas.width, canvas.height);
    bitmap.close();
    const blob = await new Promise<Blob | null>((resolve) => canvas.toBlob(resolve, "image/jpeg", 0.85));
    return blob ?? file;
  } catch {
    return file;
  }
}

interface Tile {
  id: string;
  file: Blob;
  preview: string | null;
  status: "uploading" | "failed";
}

/** A local preview while the photo uploads; none where the browser cannot make one (the tile still shows progress). */
function previewOf(file: Blob): string | null {
  try {
    return typeof URL.createObjectURL === "function" ? URL.createObjectURL(file) : null;
  } catch {
    return null;
  }
}
const forget = (tile: Tile) => {
  if (tile.preview && typeof URL.revokeObjectURL === "function") URL.revokeObjectURL(tile.preview);
};

/**
 * Photos of the clothes (required before "Picked up"). Each photo uploads as soon as it is taken and is then saved on
 * the order straight away (PUT pickup-photos with every saved key), so there is no separate save button. Uploads run
 * one after another so two saves never race.
 */
function PickupPhotos({ order }: { order: DriverOrder }) {
  const { t } = useI18n();
  const queryClient = useQueryClient();
  const [tiles, setTiles] = useState<Tile[]>([]);
  const [error, setError] = useState<string | null>(null);
  const queue = useRef<Promise<void>>(Promise.resolve());
  const nextId = useRef(0);

  const savedUrls = order.intake?.photoUrls ?? [];
  const savedKeys = order.intake?.photoKeys ?? [];
  const room = MAX_PICKUP_PHOTOS - savedUrls.length - tiles.length;

  /** The order as last saved, so a queued save builds on the photos saved just before it. */
  const latest = () => queryClient.getQueryData<DriverOrder>(keys.order(order.id)) ?? order;

  async function save(photoKeys: string[]) {
    const current = latest();
    const updated = await partnerApi.savePickupPhotos(order.id, { photoKeys, note: current.intake?.note ?? undefined });
    queryClient.setQueryData(keys.order(order.id), updated);
  }

  function enqueue(job: () => Promise<void>) {
    queue.current = queue.current.then(job, job);
  }

  function upload(tile: Tile) {
    enqueue(async () => {
      try {
        const up = await partnerApi.uploadPickupPhoto(await shrinkPhoto(tile.file));
        await save([...(latest().intake?.photoKeys ?? []), up.key]);
        forget(tile);
        setTiles((ts) => ts.filter((x) => x.id !== tile.id));
      } catch {
        setTiles((ts) => ts.map((x) => (x.id === tile.id ? { ...x, status: "failed" } : x)));
      }
    });
  }

  function onFiles(files: FileList | null) {
    setError(null);
    const chosen = Array.from(files ?? []);
    if (chosen.length > room) setError(t.pickup.photosMax);
    const added = chosen.slice(0, Math.max(0, room)).map<Tile>((file) => ({
      id: `t${nextId.current++}`,
      file,
      preview: previewOf(file),
      status: "uploading",
    }));
    setTiles((ts) => [...ts, ...added]);
    added.forEach(upload);
  }

  function retry(tile: Tile) {
    const again = { ...tile, status: "uploading" as const };
    setTiles((ts) => ts.map((x) => (x.id === tile.id ? again : x)));
    upload(again);
  }

  function discard(tile: Tile) {
    forget(tile);
    setTiles((ts) => ts.filter((x) => x.id !== tile.id));
  }

  function removeSaved(key: string) {
    setError(null);
    enqueue(async () => {
      try {
        await save((latest().intake?.photoKeys ?? []).filter((k) => k !== key));
      } catch (err) {
        setError(describeError(err, t).message);
      }
    });
  }

  return (
    <Card className="flex flex-col gap-3">
      <h2 className="text-[13px] font-semibold uppercase tracking-wide text-muted">{t.pickup.photosTitle}</h2>
      <p className="text-[15px] text-muted">{t.pickup.photosHint}</p>
      {savedUrls.length || tiles.length ? (
        <ul className="grid grid-cols-3 gap-2">
          {savedUrls.map((url, i) => (
            <li key={url} className="relative aspect-square overflow-hidden rounded-xl bg-surface-soft">
              {/* eslint-disable-next-line @next/next/no-img-element -- a static export: plain images. */}
              <img src={url} alt={t.pickup.photo(i + 1)} className="size-full object-cover" />
              {savedUrls.length > 1 && savedKeys[i] ? (
                <button
                  type="button"
                  aria-label={t.pickup.removePhoto(i + 1)}
                  onClick={() => removeSaved(savedKeys[i])}
                  className="absolute right-1 top-1 flex size-9 items-center justify-center rounded-full bg-scrim text-white"
                >
                  <X aria-hidden className="size-5" />
                </button>
              ) : null}
            </li>
          ))}
          {tiles.map((tile, i) => {
            const n = savedUrls.length + i + 1;
            return (
              <li key={tile.id} className="relative aspect-square overflow-hidden rounded-xl bg-surface-soft">
                {tile.preview ? (
                  // eslint-disable-next-line @next/next/no-img-element -- a local preview of the photo being uploaded.
                  <img src={tile.preview} alt={t.pickup.photo(n)} className="size-full object-cover opacity-60" />
                ) : null}
                {tile.status === "uploading" ? (
                  <div role="status" className="absolute inset-0 flex items-center justify-center text-primary">
                    <Loader2 aria-hidden className="size-7 animate-spin" />
                    <span className="sr-only">{t.pickup.uploading}</span>
                  </div>
                ) : (
                  <div className="absolute inset-0 flex flex-col items-center justify-center gap-1 bg-danger-soft/90 p-1 text-center">
                    <p role="alert" className="text-[13px] font-semibold leading-tight text-danger">
                      {t.pickup.uploadFailed}
                    </p>
                    <div className="flex gap-1">
                      <button
                        type="button"
                        aria-label={t.pickup.retryPhoto(n)}
                        onClick={() => retry(tile)}
                        className="flex size-9 items-center justify-center rounded-full bg-surface text-danger"
                      >
                        <RotateCw aria-hidden className="size-5" />
                      </button>
                      <button
                        type="button"
                        aria-label={t.pickup.removePhoto(n)}
                        onClick={() => discard(tile)}
                        className="flex size-9 items-center justify-center rounded-full bg-surface text-danger"
                      >
                        <X aria-hidden className="size-5" />
                      </button>
                    </div>
                  </div>
                )}
              </li>
            );
          })}
        </ul>
      ) : null}
      {error ? <p className="text-[15px] font-medium text-danger">{error}</p> : null}
      <label
        className={cx(
          "inline-flex min-h-12 w-full select-none items-center justify-center gap-2 rounded-xl border-2 px-4 text-base font-semibold",
          room > 0 ? "cursor-pointer border-primary bg-surface text-primary active:bg-primary-soft" : "border-border text-muted",
        )}
      >
        <Camera aria-hidden className="size-5" />
        {t.pickup.addPhoto}
        <input
          type="file"
          accept="image/*"
          capture="environment"
          multiple
          disabled={room <= 0}
          className="sr-only"
          onChange={(e) => {
            onFiles(e.target.files);
            e.target.value = "";
          }}
        />
      </label>
      {room <= 0 ? <p className="text-[13px] text-muted">{t.pickup.photosMax}</p> : null}
    </Card>
  );
}

interface Line {
  catalogItemId: string;
  name: string;
  unit: ItemUnit;
  unitPricePaise: number;
  quantity: number;
}

const linesOf = (items: ReadonlyArray<Pick<OrderItem, "catalogItemId" | "name" | "unit" | "unitPricePaise" | "quantity">>): Line[] =>
  items.map((i) => ({ catalogItemId: i.catalogItemId!, name: i.name, unit: i.unit, unitPricePaise: i.unitPricePaise, quantity: i.quantity }));
const linesKey = (lines: readonly Line[]) => lines.map((l) => `${l.catalogItemId}:${l.quantity}`).join(",");
const toRequest = (lines: readonly Line[]) => lines.map((l) => ({ catalogItemId: l.catalogItemId, quantity: l.quantity }));

/**
 * The booked items with steppers, remove and "Add item". The total comes from the API (POST items/quote) as the partner
 * edits. A lower or equal total saves at once; a higher one waits for the customer's OK in the customer app, and the
 * banner follows their decision as the order refreshes (realtime order events).
 */
function PickupItems({ order, onDirtyChange }: { order: DriverOrder; onDirtyChange: (dirty: boolean) => void }) {
  const { t } = useI18n();
  const queryClient = useQueryClient();
  const pending = pendingRequest(order);
  const [draft, setDraft] = useState<Line[]>(() => linesOf(order.items));
  const [base, setBase] = useState({ revision: order.revision, items: linesKey(linesOf(order.items)) });
  const [watching, setWatching] = useState<string | null>(pending?.id ?? null);
  const [notice, setNotice] = useState<"updated" | "approved" | "kept" | null>(null);
  const [adding, setAdding] = useState(false);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);

  // Adjusting state while rendering (React's pattern for "state from the last render"): the saved items changed (a save,
  // the customer's OK, or staff), so the draft starts again from them.
  const orderKey = linesKey(linesOf(order.items));
  if (order.revision !== base.revision || orderKey !== base.items) {
    setBase({ revision: order.revision, items: orderKey });
    setDraft(linesOf(order.items));
  }
  // The request we are waiting on was decided: approved shows the new items above; declined or expired keeps the old.
  if (pending && pending.id !== watching) {
    setWatching(pending.id);
    setNotice(null);
  } else if (!pending && watching) {
    const decided = order.adjustments?.find((a) => a.id === watching);
    setWatching(null);
    setNotice(decided?.status === "APPROVED" ? "approved" : "kept");
    setDraft(linesOf(order.items));
  }

  const editable = order.items.every((i) => i.catalogItemId);
  const dirty = !pending && editable && linesKey(draft) !== orderKey;
  useEffect(() => onDirtyChange(dirty), [dirty, onDirtyChange]);

  const quote = useQuery({
    queryKey: keys.quote(order.id, order.revision, linesKey(draft)),
    queryFn: () => partnerApi.quoteItems(order.id, { items: toRequest(draft), expectedRevision: order.revision }),
    enabled: dirty && draft.length > 0,
    placeholderData: keepPreviousData,
    staleTime: 30_000,
  });
  const catalog = useQuery({ queryKey: keys.catalog, queryFn: partnerApi.catalog, enabled: adding, staleTime: 10 * 60_000 });

  function change(id: string, by: number) {
    setNotice(null);
    setDraft((ls) => ls.map((l) => (l.catalogItemId === id ? { ...l, quantity: Math.min(500, Math.max(1, l.quantity + by)) } : l)));
  }

  function remove(id: string) {
    setNotice(null);
    setDraft((ls) => (ls.length > 1 ? ls.filter((l) => l.catalogItemId !== id) : ls));
  }

  function add(item: { id: string; name: string; unit: ItemUnit; effectivePricePaise: number }) {
    setNotice(null);
    setDraft((ls) =>
      ls.some((l) => l.catalogItemId === item.id)
        ? ls.map((l) => (l.catalogItemId === item.id ? { ...l, quantity: Math.min(500, l.quantity + 1) } : l))
        : [...ls, { catalogItemId: item.id, name: item.name, unit: item.unit, unitPricePaise: item.effectivePricePaise, quantity: 1 }],
    );
    setAdding(false);
  }

  async function save() {
    setSaving(true);
    setError(null);
    try {
      const updated = await partnerApi.updateItems(order.id, { items: toRequest(draft), expectedRevision: order.revision });
      queryClient.setQueryData(keys.order(order.id), updated);
      if (!pendingRequest(updated)) setNotice("updated");
      void queryClient.invalidateQueries({ queryKey: keys.activeTasks });
    } catch (err) {
      setError(describeError(err, t).message);
      void queryClient.invalidateQueries({ queryKey: keys.order(order.id) });
    } finally {
      setSaving(false);
    }
  }

  const shown = pending ? linesOf(pending.itemsAfter) : editable ? draft : linesOf(order.items);
  const locked = !editable || Boolean(pending) || saving;

  return (
    <Card className="flex flex-col gap-3">
      <h2 className="text-[13px] font-semibold uppercase tracking-wide text-muted">{t.pickup.itemsTitle}</h2>
      {pending ? (
        <Banner tone="warning">{t.pickup.waiting(rupees(pending.newTotalPaise), rupees(pending.oldTotalPaise))}</Banner>
      ) : notice === "kept" ? (
        <Banner tone="info">{t.pickup.kept}</Banner>
      ) : notice === "approved" ? (
        <Banner tone="success">{t.pickup.approved}</Banner>
      ) : notice === "updated" ? (
        <Banner tone="success">{t.pickup.itemsUpdated}</Banner>
      ) : null}
      <p className="text-[15px] text-muted">{editable ? t.pickup.itemsHint : t.pickup.itemsFixed}</p>
      <ul className="flex flex-col divide-y divide-border">
        {shown.map((line, i) => (
          <li key={line.catalogItemId ?? i} className="flex items-center gap-2 py-2 text-[15px]">
            <div className="flex min-w-0 flex-1 flex-col">
              <span className="truncate">{line.name}</span>
              <span className="text-[13px] text-muted tabular">{rupees(line.unitPricePaise)}</span>
            </div>
            {locked ? (
              <span className="shrink-0 font-semibold tabular">{t.units[line.unit](line.quantity)}</span>
            ) : (
              <>
                <button
                  type="button"
                  aria-label={t.pickup.less(line.name)}
                  disabled={line.quantity <= 1}
                  onClick={() => change(line.catalogItemId, -1)}
                  className="flex size-11 items-center justify-center rounded-full border-2 border-primary text-primary disabled:border-border disabled:text-muted"
                >
                  <Minus aria-hidden className="size-5" />
                </button>
                <span className="w-14 shrink-0 text-center font-semibold tabular">{t.units[line.unit](line.quantity)}</span>
                <button
                  type="button"
                  aria-label={t.pickup.more(line.name)}
                  disabled={line.quantity >= 500}
                  onClick={() => change(line.catalogItemId, 1)}
                  className="flex size-11 items-center justify-center rounded-full border-2 border-primary text-primary disabled:border-border disabled:text-muted"
                >
                  <Plus aria-hidden className="size-5" />
                </button>
                <button
                  type="button"
                  aria-label={t.pickup.remove(line.name)}
                  disabled={draft.length <= 1}
                  onClick={() => remove(line.catalogItemId)}
                  className="flex size-11 items-center justify-center rounded-full text-danger disabled:text-muted"
                >
                  <Trash2 aria-hidden className="size-5" />
                </button>
              </>
            )}
          </li>
        ))}
      </ul>

      {!locked ? (
        <Button variant="secondary" onClick={() => setAdding(true)}>
          <Plus aria-hidden className="size-5" />
          {t.pickup.addItem}
        </Button>
      ) : null}

      {dirty ? (
        <div className="flex flex-col gap-1 rounded-xl bg-surface-soft px-3 py-2" aria-live="polite">
          {quote.data ? (
            <>
              <p className="text-lg font-bold tabular">
                {t.pickup.newTotal(rupees(quote.data.newTotalPaise))}{" "}
                <span className="text-[15px] font-medium text-muted">({t.pickup.was(rupees(quote.data.oldTotalPaise))})</span>
              </p>
              {quote.data.requiresApproval ? <p className="text-[15px] text-warning">{t.pickup.needsOk}</p> : null}
            </>
          ) : quote.isError ? (
            <p className="text-[15px] text-danger">{describeError(quote.error, t).message}</p>
          ) : (
            <p className="text-[15px] text-muted">{t.pickup.checking}</p>
          )}
        </div>
      ) : (
        <p className="text-[15px]">
          {t.pickup.total}: <span className="font-semibold tabular">{rupees(order.totalPaise)}</span>
        </p>
      )}

      {error ? (
        <p role="alert" className="text-[15px] font-medium text-danger">
          {error}
        </p>
      ) : null}

      {dirty ? (
        <div className="flex flex-col gap-2">
          <Button busy={saving} onClick={() => void save()}>
            {t.pickup.saveItems}
          </Button>
          <Button variant="ghost" disabled={saving} onClick={() => setDraft(linesOf(order.items))}>
            {t.pickup.undo}
          </Button>
        </div>
      ) : null}

      <Sheet open={adding} title={t.pickup.addItemTitle} onClose={() => setAdding(false)}>
        <div className="-mx-1 flex max-h-[55vh] flex-col gap-4 overflow-y-auto px-1">
          {catalog.isPending ? <Spinner label={t.common.loading} /> : null}
          {catalog.isError ? <p className="text-[15px] text-danger">{describeError(catalog.error, t).message}</p> : null}
          {catalog.data
            ?.filter((c) => c.isActive && c.items.some((i) => i.isActive))
            .map((category) => (
              <section key={category.id} className="flex flex-col gap-2">
                <h3 className="text-[13px] font-semibold uppercase tracking-wide text-muted">{category.name}</h3>
                {category.items
                  .filter((i) => i.isActive)
                  .map((item) => (
                    <button
                      key={item.id}
                      type="button"
                      aria-label={t.pickup.addThis(item.name, rupees(item.effectivePricePaise))}
                      onClick={() => add(item)}
                      className="flex min-h-12 items-center justify-between gap-3 rounded-xl border border-border px-3 text-left text-[15px] active:bg-primary-soft"
                    >
                      <span>{item.name}</span>
                      <span className="shrink-0 font-semibold tabular">{rupees(item.effectivePricePaise)}</span>
                    </button>
                  ))}
              </section>
            ))}
          {catalog.data && !catalog.data.some((c) => c.isActive && c.items.some((i) => i.isActive)) ? (
            <p className="text-[15px] text-muted">{t.pickup.noCatalog}</p>
          ) : null}
        </div>
        <Button variant="ghost" onClick={() => setAdding(false)}>
          {t.common.close}
        </Button>
      </Sheet>
    </Card>
  );
}

/** The pickup at the door: photos of the clothes, then the items. Shown above the "Picked up" button. */
export function PickupStep({ order, onItemsDirtyChange }: { order: DriverOrder; onItemsDirtyChange: (dirty: boolean) => void }) {
  return (
    <>
      <PickupPhotos order={order} />
      <PickupItems order={order} onDirtyChange={onItemsDirtyChange} />
    </>
  );
}
