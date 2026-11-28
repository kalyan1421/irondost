import { Stars } from "@/components/stars";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import type { Order } from "@/lib/api/types";
import { dateTime } from "@/lib/format";
import { cn } from "@/lib/utils";

/** The customer's 1–5★ rating of a delivered order. Only delivered orders can be rated. */
export function RatingCard({ order }: { order: Order }) {
  if (order.status !== "DELIVERED") return null;
  const r = order.rating;
  const low = r != null && r.stars <= 3;
  return (
    <Card className={cn(low && "border-amber-500/40")}>
      <CardHeader>
        <CardTitle className="text-base">Rating</CardTitle>
        {!r ? <CardDescription>Not rated yet. Customers can rate for 14 days after delivery.</CardDescription> : null}
      </CardHeader>
      {r ? (
        <CardContent className="grid gap-2">
          <div className="flex items-center gap-2">
            <Stars value={r.stars} className="[&_svg]:size-5" />
            <span className="tabular text-sm font-medium">{r.stars} / 5</span>
          </div>
          {r.comment ? <p className="whitespace-pre-line text-sm">{r.comment}</p> : null}
          <p className="text-xs text-muted-foreground">
            Rated {dateTime(r.createdAt)}
            {r.updatedAt !== r.createdAt ? ` · changed ${dateTime(r.updatedAt)}` : ""}
          </p>
        </CardContent>
      ) : null}
    </Card>
  );
}
