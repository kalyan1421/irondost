"use client";

import { Camera, Loader2, Minus, Pencil, Plus, X } from "lucide-react";
import { useRef, useState } from "react";
import { toast } from "sonner";
import { Field } from "@/components/page";
import { Button } from "@/components/ui/button";
import { Card, CardAction, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Textarea } from "@/components/ui/textarea";
import { api, errorMessage, unwrap } from "@/lib/api/client";
import { useApiMutation } from "@/lib/api/mutation";
import type { Order, OrderIntake, OrderStatus } from "@/lib/api/types";
import { ACCEPTED_IMAGE_TYPES, MAX_IMAGE_BYTES, uploadIntakePhoto } from "@/lib/api/upload";
import { dateTime } from "@/lib/format";
import { mapWithLimit, shrinkPhoto } from "@/lib/image-resize";

/** The count can be recorded from booking (staff pick up unassigned orders themselves) until the order is at the workshop. */
const EDITABLE: OrderStatus[] = ["PENDING", "PICKUP_ASSIGNED", "PICKED_UP", "PROCESSING"];
export const MAX_INTAKE_PHOTOS = 5;
const MAX_COUNT = 999;
const NOTE_MAX = 300;
/** Photo uploads in flight at once. */
const PARALLEL_UPLOADS = 3;

interface Photo {
  /** Storage key to send; null for a saved photo whose key could not be read from its URL. */
  key: string | null;
  url: string;
}

/** Fallback for an API without `photoKeys`: keys look like `intake/<uuid>.webp` and each URL ends with its key. */
function keyFromUrl(url: string): string | null {
  const m = /(intake\/[^/?#]+)(?:[?#].*)?$/.exec(url);
  return m ? m[1] : null;
}

/**
 * Saved photos with their storage keys, so saving the count again keeps them (the API deletes photos left out).
 * The admin view sends `photoKeys` in the same order as `photoUrls`.
 */
function savedPhotos(intake: OrderIntake | null): Photo[] {
  if (!intake) return [];
  return intake.photoUrls.map((url, i) => ({ key: intake.photoKeys?.[i] ?? keyFromUrl(url), url }));
}

function bookedPieces(order: Order): number {
  return order.items.filter((i) => i.unit !== "KG").reduce((sum, i) => sum + i.quantity, 0);
}

/**
 * Pieces counted at the door, with photos, so the customer sees what was collected. Built for a phone: big stepper,
 * the camera opens straight from the photo button, and the save button can also mark the order picked up.
 */
export function IntakeCard({ order }: { order: Order }) {
  const editable = EDITABLE.includes(order.status);
  const intake = order.intake ?? null;
  const [editing, setEditing] = useState(false);

  if (!editable && !intake) return null;

  const showForm = editable && (!intake || editing);
  return (
    <Card>
      <CardHeader>
        <CardTitle className="text-base">Counted at pickup</CardTitle>
        <CardDescription>
          {showForm
            ? "Count the pieces and take photos at the door. The customer sees the count and photos in the app."
            : "What the partner counted at the door. The customer sees this in the app."}
        </CardDescription>
        {editable && intake && !editing ? (
          <CardAction>
            <Button variant="outline" size="sm" onClick={() => setEditing(true)}>
              <Pencil /> Edit
            </Button>
          </CardAction>
        ) : null}
      </CardHeader>
      <CardContent>
        {showForm ? (
          <IntakeForm key={intake?.recordedAt ?? "new"} order={order} intake={intake} onDone={() => setEditing(false)} onCancel={intake ? () => setEditing(false) : undefined} />
        ) : intake ? (
          <IntakeSummary intake={intake} />
        ) : null}
      </CardContent>
    </Card>
  );
}

function IntakeSummary({ intake }: { intake: OrderIntake }) {
  return (
    <div className="grid gap-4">
      <dl className="grid gap-4 sm:grid-cols-2">
        <Field label="Pieces">
          <span className="tabular text-lg font-semibold">{intake.count}</span>
        </Field>
        <Field label="Recorded">
          {dateTime(intake.recordedAt)}
          {intake.recordedBy?.name ? <span className="text-muted-foreground"> by {intake.recordedBy.name}</span> : null}
        </Field>
        {intake.note ? (
          <Field label="Note" className="sm:col-span-2">
            <span className="whitespace-pre-line">{intake.note}</span>
          </Field>
        ) : null}
      </dl>
      {intake.photoUrls.length > 0 ? (
        <div className="grid grid-cols-3 gap-2 sm:grid-cols-5">
          {intake.photoUrls.map((url, i) => (
            <a key={url} href={url} target="_blank" rel="noreferrer" className="aspect-square overflow-hidden rounded-md border bg-muted">
              {/* eslint-disable-next-line @next/next/no-img-element -- uploaded images; next/image is not configured for the bucket host */}
              <img src={url} alt={`Pickup photo ${i + 1} of ${intake.photoUrls.length}; open full image`} className="size-full object-cover" loading="lazy" />
            </a>
          ))}
        </div>
      ) : null}
    </div>
  );
}

function IntakeForm({
  order,
  intake,
  onDone,
  onCancel,
}: {
  order: Order;
  intake: OrderIntake | null;
  onDone: () => void;
  onCancel?: () => void;
}) {
  const booked = bookedPieces(order);
  const [count, setCount] = useState(intake?.count ?? booked);
  const [note, setNote] = useState(intake?.note ?? "");
  const [photos, setPhotos] = useState<Photo[]>(() => savedPhotos(intake));
  const [uploading, setUploading] = useState(0);
  const fileInput = useRef<HTMLInputElement>(null);

  const canMarkPickedUp = order.status === "PICKUP_ASSIGNED" && order.allowedNextStatuses.includes("PICKED_UP");
  const unreadable = photos.filter((p) => !p.key).length;
  // Uploads in flight hold a place too, so a second pick while uploading cannot go over the limit.
  const room = MAX_INTAKE_PHOTOS - photos.length - uploading;
  const valid = count >= 1 && count <= MAX_COUNT && note.length <= NOTE_MAX;

  const save = useApiMutation(
    async ({ markPickedUp }: { markPickedUp: boolean }) => {
      const saved = await unwrap(
        api.PUT("/v1/admin/orders/{id}/intake", {
          params: { path: { id: order.id } },
          body: {
            count,
            ...(note.trim() ? { note: note.trim() } : {}),
            photoKeys: photos.flatMap((p) => (p.key ? [p.key] : [])),
          },
        }),
      );
      if (!markPickedUp) return { order: saved, pickedUp: false };
      try {
        const moved = await unwrap(
          api.POST("/v1/admin/orders/{id}/status", { params: { path: { id: order.id } }, body: { status: "PICKED_UP" } }),
        );
        return { order: moved, pickedUp: true };
      } catch (err) {
        // The count is saved; only the status change failed. Say so rather than reporting the whole thing as failed.
        toast.error(`Count saved, but the order was not marked picked up: ${errorMessage(err)}`);
        return { order: saved, pickedUp: false };
      }
    },
    {
      invalidate: [["order", order.id], ["orders"], ["dashboard"]],
      success: (r) => (r.pickedUp ? `${count} pieces saved. ${order.orderNumber} is picked up.` : `${count} pieces saved`),
      onSuccess: onDone,
    },
  );

  async function addFiles(list: FileList | null) {
    const files = Array.from(list ?? []);
    if (fileInput.current) fileInput.current.value = "";
    if (files.length === 0) return;
    if (files.length > room) toast.warning(`Only ${MAX_INTAKE_PHOTOS} photos fit. The first ${Math.max(room, 0)} were added.`);
    const accepted = files.slice(0, Math.max(room, 0)).filter((file) => {
      if (file.type && !file.type.startsWith("image/")) {
        toast.error(`${file.name} is not a photo.`);
        return false;
      }
      return true;
    });
    // Shrunk on the phone first (1600 px JPEG), then up to 3 at a time: a camera photo is several MB on a slow network.
    await mapWithLimit(accepted, PARALLEL_UPLOADS, async (original) => {
      setUploading((n) => n + 1);
      try {
        const file = await shrinkPhoto(original);
        if (file.size > MAX_IMAGE_BYTES) {
          toast.error(`${original.name} is larger than 8 MB.`);
          return;
        }
        const up = await uploadIntakePhoto(file);
        setPhotos((p) => (p.length < MAX_INTAKE_PHOTOS ? [...p, { key: up.key, url: up.url }] : p));
      } catch (err) {
        toast.error(`Photo not uploaded: ${errorMessage(err)}`);
      } finally {
        setUploading((n) => n - 1);
      }
    });
  }

  const busy = save.isPending || uploading > 0;

  return (
    <form
      className="grid gap-5"
      onSubmit={(e) => {
        e.preventDefault();
        if (valid && !busy) save.mutate({ markPickedUp: false });
      }}
    >
      <div className="grid gap-2">
        <Label htmlFor="intake-count">Pieces counted</Label>
        <div className="flex items-center gap-2">
          <Button
            type="button"
            variant="outline"
            size="icon"
            className="size-12 shrink-0"
            aria-label="One piece fewer"
            disabled={count <= 1}
            onClick={() => setCount((c) => Math.max(1, c - 1))}
          >
            <Minus className="size-5" />
          </Button>
          <Input
            id="intake-count"
            inputMode="numeric"
            pattern="[0-9]*"
            className="tabular h-12 w-20 text-center text-xl font-semibold"
            value={count === 0 ? "" : count}
            onChange={(e) => {
              const n = Number(e.target.value.replace(/\D/g, "") || "0");
              setCount(Math.min(MAX_COUNT, n));
            }}
          />
          <Button
            type="button"
            variant="outline"
            size="icon"
            className="size-12 shrink-0"
            aria-label="One piece more"
            disabled={count >= MAX_COUNT}
            onClick={() => setCount((c) => Math.min(MAX_COUNT, c + 1))}
          >
            <Plus className="size-5" />
          </Button>
        </div>
        <p className="text-xs text-muted-foreground">
          Booked: {booked} {booked === 1 ? "piece" : "pieces"}
          {count !== booked && count > 0 ? ". If the count changes the bill, edit the items as well." : "."}
        </p>
        {count < 1 ? <p className="text-xs text-destructive">Count at least 1 piece.</p> : null}
      </div>

      <div className="grid gap-2">
        <div className="flex items-baseline justify-between gap-2">
          <Label htmlFor="intake-photos">Photos</Label>
          <span className="tabular text-xs text-muted-foreground">
            {photos.length} of {MAX_INTAKE_PHOTOS}
          </span>
        </div>
        <div className="grid grid-cols-3 gap-2 sm:grid-cols-5">
          {photos.map((p, i) => (
            <div key={p.url} className="relative aspect-square overflow-hidden rounded-md border bg-muted">
              {/* eslint-disable-next-line @next/next/no-img-element -- uploaded images; next/image is not configured for the bucket host */}
              <img src={p.url} alt={`Pickup photo ${i + 1}`} className="size-full object-cover" />
              <button
                type="button"
                className="absolute right-1 top-1 flex size-8 items-center justify-center rounded-full bg-background/90 shadow-sm ring-1 ring-border disabled:opacity-50"
                aria-label={`Remove photo ${i + 1}`}
                disabled={save.isPending}
                onClick={() => setPhotos((list) => list.filter((x) => x.url !== p.url))}
              >
                <X className="size-4" />
              </button>
            </div>
          ))}
          {Array.from({ length: uploading }, (_, i) => (
            <div key={`up-${i}`} className="flex aspect-square items-center justify-center rounded-md border border-dashed bg-muted/50">
              <Loader2 className="size-5 animate-spin text-muted-foreground" aria-label="Uploading photo" />
            </div>
          ))}
          {photos.length + uploading < MAX_INTAKE_PHOTOS ? (
            <label
              htmlFor="intake-photos"
              className="flex aspect-square cursor-pointer flex-col items-center justify-center gap-1 rounded-md border border-dashed text-xs text-muted-foreground hover:bg-muted/50 focus-within:ring-2 focus-within:ring-ring"
            >
              <Camera className="size-6" />
              Add photo
              <input
                ref={fileInput}
                id="intake-photos"
                type="file"
                accept={["image/*", ...ACCEPTED_IMAGE_TYPES].join(",")}
                capture="environment"
                multiple
                className="sr-only"
                disabled={save.isPending || uploading > 0}
                onChange={(e) => void addFiles(e.target.files)}
              />
            </label>
          ) : null}
        </div>
        {unreadable > 0 ? (
          <p className="text-xs text-amber-700 dark:text-amber-400">
            {unreadable === 1 ? "1 saved photo" : `${unreadable} saved photos`} cannot be kept when saving again. Take {unreadable === 1 ? "it" : "them"} again if needed.
          </p>
        ) : null}
      </div>

      <div className="grid gap-2">
        <Label htmlFor="intake-note">
          Note <span className="font-normal text-muted-foreground">(optional)</span>
        </Label>
        <Textarea
          id="intake-note"
          rows={2}
          maxLength={NOTE_MAX}
          placeholder="e.g. 1 shirt has a torn pocket"
          value={note}
          onChange={(e) => setNote(e.target.value)}
        />
      </div>

      <div className="flex flex-col gap-2 sm:flex-row sm:flex-wrap sm:justify-end">
        {onCancel ? (
          <Button type="button" variant="ghost" className="h-11 sm:h-9" disabled={save.isPending} onClick={onCancel}>
            Cancel
          </Button>
        ) : null}
        <Button type="submit" variant={canMarkPickedUp ? "outline" : "default"} className="h-11 sm:h-9" disabled={!valid || busy}>
          {save.isPending && !save.variables?.markPickedUp ? "Saving…" : "Save count"}
        </Button>
        {canMarkPickedUp ? (
          <Button
            type="button"
            className="h-11 sm:h-9"
            disabled={!valid || busy}
            onClick={() => save.mutate({ markPickedUp: true })}
          >
            {save.isPending && save.variables?.markPickedUp ? "Saving…" : "Save and mark picked up"}
          </Button>
        ) : null}
      </div>
    </form>
  );
}
