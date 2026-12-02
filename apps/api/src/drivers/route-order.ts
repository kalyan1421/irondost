import { SLOT_ORDER } from '../common/time.js';
import type { TimeSlot } from '../generated/prisma/enums.js';
import { distanceKm } from '../settings/service-area.js';

export interface Point {
  latitude: number;
  longitude: number;
}

export interface RoutableStop {
  slot: TimeSlot;
  latitude: number | null;
  longitude: number | null;
}

const hasPoint = (s: RoutableStop): s is RoutableStop & Point => s.latitude !== null && s.longitude !== null;

/**
 * The order to visit a day's stops in, without any routing service: slot window by slot window (morning, noon, evening),
 * and within a window always the nearest stop next (nearest neighbour), starting from `origin` (the partner's last known
 * location, else the hub) and carrying on from the last stop of the window before. Stops without a map pin cannot be
 * placed: they come last, in window order. Ties and a missing origin keep the order the stops were given in.
 */
export function orderRoute<T extends RoutableStop>(stops: readonly T[], origin: Point | null): T[] {
  const placed: T[] = [];
  let here: Point | null = origin;
  for (const slot of SLOT_ORDER) {
    const left = stops.filter((s) => s.slot === slot && hasPoint(s));
    while (left.length > 0) {
      let best = 0;
      if (here) {
        let bestKm = Infinity;
        left.forEach((s, i) => {
          const km = distanceKm(here!.latitude, here!.longitude, s.latitude!, s.longitude!);
          if (km < bestKm) {
            bestKm = km;
            best = i;
          }
        });
      }
      const [next] = left.splice(best, 1);
      placed.push(next);
      here = { latitude: next.latitude!, longitude: next.longitude! };
    }
  }
  const unplaced = SLOT_ORDER.flatMap((slot) => stops.filter((s) => s.slot === slot && !hasPoint(s)));
  return [...placed, ...unplaced];
}
