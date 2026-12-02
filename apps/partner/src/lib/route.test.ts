import { describe, expect, it } from "vitest";
import { MAX_WAYPOINTS, routeUrls, stopDirectionsUrl } from "./route";

const pin = (n: number) => ({ latitude: Number((17.4 + n / 100).toFixed(2)), longitude: 78.45, address: `Stop ${n}, Hyderabad` });
const noPin = { latitude: null, longitude: null, address: "Road 12, Banjara Hills" };

describe("stopDirectionsUrl", () => {
  it("goes to the exact pin, else searches the address", () => {
    expect(stopDirectionsUrl(pin(1))).toBe("https://www.google.com/maps/dir/?api=1&destination=17.41%2C78.45&travelmode=driving");
    expect(stopDirectionsUrl(noPin)).toBe(
      "https://www.google.com/maps/dir/?api=1&destination=Road%2012%2C%20Banjara%20Hills&travelmode=driving",
    );
  });
});

describe("routeUrls", () => {
  it("makes one link through every pinned stop in order, the last as destination", () => {
    const [url, ...rest] = routeUrls([pin(1), pin(2), noPin, pin(3)]);
    expect(rest).toEqual([]);
    const u = new URL(url);
    expect(u.searchParams.get("destination")).toBe("17.43,78.45");
    expect(u.searchParams.get("waypoints")).toBe("17.41,78.45|17.42,78.45");
    expect(u.searchParams.get("origin")).toBeNull();
  });

  it("leaves out waypoints for a single stop and gives nothing without pins", () => {
    expect(new URL(routeUrls([pin(1)])[0]).searchParams.has("waypoints")).toBe(false);
    expect(routeUrls([noPin])).toEqual([]);
    expect(routeUrls([])).toEqual([]);
  });

  it(`splits a long day into parts of ${MAX_WAYPOINTS} waypoints and a destination`, () => {
    const stops = Array.from({ length: 23 }, (_, i) => pin(i + 1));
    const urls = routeUrls(stops).map((x) => new URL(x));
    expect(urls).toHaveLength(3);
    expect(urls[0].searchParams.get("waypoints")!.split("|")).toHaveLength(MAX_WAYPOINTS);
    expect(urls[0].searchParams.get("destination")).toBe("17.5,78.45");
    expect(urls[1].searchParams.get("waypoints")!.split("|")[0]).toBe("17.51,78.45");
    expect(urls[2].searchParams.get("waypoints")!.split("|")).toHaveLength(2);
    expect(urls[2].searchParams.get("destination")).toBe("17.63,78.45");
  });
});
