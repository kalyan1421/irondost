import { Star } from "lucide-react";
import { cn } from "@/lib/utils";

/** 1–5 filled stars, with the number for screen readers. */
export function Stars({ value, className }: { value: number; className?: string }) {
  const rounded = Math.round(value);
  return (
    <span className={cn("inline-flex items-center gap-0.5", className)} role="img" aria-label={`${value} out of 5 stars`}>
      {[1, 2, 3, 4, 5].map((n) => (
        <Star
          key={n}
          aria-hidden
          className={cn("size-4", n <= rounded ? "fill-amber-400 text-amber-400" : "text-muted-foreground/40")}
        />
      ))}
    </span>
  );
}

/** "4.3" from an average, or a dash when there are no ratings. */
export function averageStars(value: number | null | undefined): string {
  return value == null ? "–" : value.toFixed(1);
}
