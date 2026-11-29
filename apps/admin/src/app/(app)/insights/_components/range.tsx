"use client";

import { useState } from "react";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { istToday } from "@/lib/format";

/** The API answers ranges of at most 180 days (it runs on a small server). */
export const MAX_RANGE_DAYS = 180;

const DATE_RE = /^\d{4}-\d{2}-\d{2}$/;

/** YYYY-MM-DD plus `days` (may be negative). Noon UTC keeps the calendar day stable. */
export function addDays(isoDate: string, days: number): string {
  const d = new Date(`${isoDate}T12:00:00Z`);
  d.setUTCDate(d.getUTCDate() + days);
  return d.toISOString().slice(0, 10);
}

/** Days from `from` to `to`, both counted. */
export function spanDays(from: string, to: string): number {
  return Math.round((Date.parse(`${to}T12:00:00Z`) - Date.parse(`${from}T12:00:00Z`)) / 86_400_000) + 1;
}

/** A real calendar date: "2026-02-30" parses (rolls over to March) but does not round-trip. */
export function isCalendarDate(value: string): boolean {
  if (!DATE_RE.test(value)) return false;
  const d = new Date(`${value}T12:00:00Z`);
  return !Number.isNaN(d.getTime()) && d.toISOString().slice(0, 10) === value;
}

export function rangeError(from: string, to: string): string | null {
  if (!isCalendarDate(from) || !isCalendarDate(to)) return "Choose both dates.";
  if (from > to) return "The start date is after the end date.";
  if (spanDays(from, to) > MAX_RANGE_DAYS) return `Choose at most ${MAX_RANGE_DAYS} days.`;
  return null;
}

export function presetRange(days: number): { from: string; to: string } {
  const to = istToday();
  return { from: addDays(to, -(days - 1)), to };
}

const PRESETS = [
  { label: "7 days", days: 7 },
  { label: "30 days", days: 30 },
  { label: "90 days", days: 90 },
  { label: "180 days", days: 180 },
];

/** Two IST dates with quick presets. Typed dates apply with the Apply button so half-typed dates do not run queries. */
export function DateRange({ from, to, onChange }: { from: string; to: string; onChange: (r: { from: string; to: string }) => void }) {
  const [draft, setDraft] = useState({ from, to });
  const [prev, setPrev] = useState({ from, to });
  // Follow outside changes (presets, the back button) without an effect.
  if (prev.from !== from || prev.to !== to) {
    setPrev({ from, to });
    setDraft({ from, to });
  }
  const error = rangeError(draft.from, draft.to);
  const dirty = draft.from !== from || draft.to !== to;
  const today = istToday();

  return (
    <div className="grid gap-2">
      <div className="flex flex-wrap gap-1.5" role="group" aria-label="Quick ranges">
        {PRESETS.map((p) => {
          const r = presetRange(p.days);
          const active = r.from === from && r.to === to;
          return (
            <Button key={p.days} size="sm" variant={active ? "default" : "outline"} aria-pressed={active} onClick={() => onChange(r)}>
              Last {p.label}
            </Button>
          );
        })}
      </div>
      <form
        className="flex flex-wrap items-end gap-2"
        onSubmit={(e) => {
          e.preventDefault();
          if (!error) onChange(draft);
        }}
      >
        <div className="grid gap-1">
          <Label htmlFor="insights-from">From</Label>
          <Input id="insights-from" type="date" className="w-40" max={today} value={draft.from} onChange={(e) => setDraft((d) => ({ ...d, from: e.target.value }))} />
        </div>
        <div className="grid gap-1">
          <Label htmlFor="insights-to">To</Label>
          <Input id="insights-to" type="date" className="w-40" max={today} value={draft.to} onChange={(e) => setDraft((d) => ({ ...d, to: e.target.value }))} />
        </div>
        <Button type="submit" variant="outline" disabled={!dirty || Boolean(error)}>
          Apply
        </Button>
        {error && dirty ? <p className="basis-full text-xs text-destructive">{error}</p> : null}
      </form>
    </div>
  );
}
