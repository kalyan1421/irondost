import { screen, within } from "@testing-library/react";
import { describe, expect, it } from "vitest";
import { en } from "@/i18n/en";
import type { DriverRoute, RouteStop } from "@/lib/api/types";
import { mockApi, renderWithProviders } from "@/test/harness";
import RoutePage from "./page";

const stop = (over: Partial<RouteStop>): RouteStop => ({
  sequence: 1,
  orderId: "o1",
  orderNumber: "ID000101",
  kind: "PICKUP",
  slot: "MORNING",
  slotLabel: "07:00–11:00",
  area: "Ameerpet, Hyderabad",
  address: "7-1-22, Lake Road, Ameerpet, Hyderabad",
  latitude: 17.41,
  longitude: 78.45,
  status: "PICKUP_ASSIGNED",
  done: false,
  ...over,
});

describe("Route page", () => {
  it("lists the stops in order with directions, the whole route, unpinned stops with a note, and finished ones", async () => {
    const route: DriverRoute = {
      date: "2026-12-06",
      origin: "PARTNER",
      stops: [
        stop({}),
        stop({ sequence: 2, orderId: "o2", orderNumber: "ID000102", kind: "DELIVERY", slot: "NOON", slotLabel: "11:00–15:00", latitude: 17.42 }),
        stop({ sequence: 3, orderId: "o3", orderNumber: "ID000103", latitude: null, longitude: null, address: "Road 12, Banjara Hills" }),
        stop({ sequence: null, orderId: "o4", orderNumber: "ID000104", done: true, status: "PICKED_UP", latitude: null, longitude: null }),
      ],
    };
    const api = mockApi({ "GET /driver/route": () => route });
    renderWithProviders(<RoutePage />);

    const whole = await screen.findByRole("link", { name: en.route.openAll });
    const url = new URL(whole.getAttribute("href")!);
    expect(url.searchParams.get("waypoints")).toBe("17.41,78.45");
    expect(url.searchParams.get("destination")).toBe("17.42,78.45");
    expect(api.sent("GET", "/driver/route")[0].query.date).toMatch(/^\d{4}-\d{2}-\d{2}$/);
    expect(screen.getByText(en.route.fromYou)).toBeInTheDocument();

    expect(screen.getByLabelText(en.route.stop(1))).toHaveTextContent("1");
    const toTwo = screen.getByRole("link", { name: en.route.directionsTo(2, "ID000102") });
    expect(toTwo).toHaveAttribute("href", expect.stringContaining("destination=17.42%2C78.45"));
    expect(toTwo).toHaveAttribute("target", "_blank");
    expect(screen.getByRole("link", { name: en.route.directionsTo(3, "ID000103") })).toHaveAttribute(
      "href",
      expect.stringContaining("destination=Road%2012%2C%20Banjara%20Hills"),
    );
    expect(screen.getByText(en.route.noPinNote)).toBeInTheDocument();
    expect(screen.getByText(en.route.noPin)).toBeInTheDocument();

    const finished = screen.getByRole("heading", { name: new RegExp(en.route.finished) }).closest("section")!;
    expect(within(finished).getByText("ID000104")).toBeInTheDocument();
    expect(within(finished).queryByRole("link", { name: /Directions/ })).not.toBeInTheDocument();
  });

  it("says when the day is empty", async () => {
    mockApi({ "GET /driver/route": () => ({ date: "2026-12-06", origin: null, stops: [] }) });
    renderWithProviders(<RoutePage />);
    expect(await screen.findByText(en.route.empty)).toBeInTheDocument();
    expect(screen.queryByRole("link", { name: en.route.openAll })).not.toBeInTheDocument();
  });
});
