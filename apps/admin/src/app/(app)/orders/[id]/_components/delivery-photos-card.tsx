import { Field } from "@/components/page";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import type { Order } from "@/lib/api/types";
import { dateTime } from "@/lib/format";

/** The photos the delivery partner took at the handover, with when and who. Shown once there are any. */
export function DeliveryPhotosCard({ order }: { order: Order }) {
  const photos = order.delivery?.photos ?? [];
  if (photos.length === 0) return null;
  const first = photos[0];
  return (
    <Card>
      <CardHeader>
        <CardTitle className="text-base">Delivery photo{photos.length === 1 ? "" : "s"}</CardTitle>
        <CardDescription>Taken by the partner at the handover. The customer sees {photos.length === 1 ? "it" : "them"} in the app.</CardDescription>
      </CardHeader>
      <CardContent className="grid gap-4">
        <dl className="grid gap-4 sm:grid-cols-2">
          <Field label="Taken">{dateTime(first.takenAt)}</Field>
          <Field label="Partner">{first.takenBy?.name ?? <span className="text-muted-foreground">Unknown</span>}</Field>
        </dl>
        <div className="grid grid-cols-3 gap-2">
          {photos.map((p, i) => (
            <a key={p.url} href={p.url} target="_blank" rel="noreferrer" className="aspect-square overflow-hidden rounded-md border bg-muted">
              {/* eslint-disable-next-line @next/next/no-img-element -- uploaded images; next/image is not configured for the bucket host */}
              <img src={p.url} alt={`Delivery photo ${i + 1} of ${photos.length}; open full image`} className="size-full object-cover" loading="lazy" />
            </a>
          ))}
        </div>
      </CardContent>
    </Card>
  );
}
