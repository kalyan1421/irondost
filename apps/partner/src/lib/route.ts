import type { RouteStop } from "./api/types";

/** Google Maps takes the destination plus at most 9 waypoints in one directions link. */
export const MAX_WAYPOINTS = 9;
const STOPS_PER_LINK = MAX_WAYPOINTS + 1;

type Place = Pick<RouteStop, "latitude" | "longitude" | "address">;

/** The exact pin when there is one, else the address text for Maps to search. */
function place(stop: Place): string {
  return stop.latitude != null && stop.longitude != null ? `${stop.latitude},${stop.longitude}` : stop.address;
}

/** One tap: Google Maps directions from where the partner is to this stop. */
export function stopDirectionsUrl(stop: Place): string {
  return `https://www.google.com/maps/dir/?api=1&destination=${encodeURIComponent(place(stop))}&travelmode=driving`;
}

/**
 * The whole route as Google Maps directions links, from where the partner is through each stop in order. Only stops
 * with a map pin (the others are found by address, one at a time). A link holds 10 stops (9 waypoints and the
 * destination), so a longer day is split into parts; each part starts from wherever the partner is when they open it.
 */
export function routeUrls(stops: readonly Place[]): string[] {
  const pinned = stops.filter((s) => s.latitude != null && s.longitude != null);
  const urls: string[] = [];
  for (let i = 0; i < pinned.length; i += STOPS_PER_LINK) {
    const part = pinned.slice(i, i + STOPS_PER_LINK);
    const destination = part[part.length - 1];
    const waypoints = part.slice(0, -1).map(place).join("|");
    urls.push(
      `https://www.google.com/maps/dir/?api=1&destination=${encodeURIComponent(place(destination))}` +
        (waypoints ? `&waypoints=${encodeURIComponent(waypoints)}` : "") +
        "&travelmode=driving",
    );
  }
  return urls;
}
