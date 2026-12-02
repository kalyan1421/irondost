import { describe, expect, it } from "vitest";
import { areaLine, directionsUrl, legAddress, legOf, legWindow, nextStep, pendingRequest, pickupBlock, quantitiesByUnit, splitSections } from "./jobs";
import { address, ME, order, OTHER } from "./test-fixtures";

describe("nextStep", () => {
  const mePickup = { pickupDriver: { id: ME, name: null, phone: null }, deliveryDriver: null };
  const meDelivery = { pickupDriver: null, deliveryDriver: { id: ME, name: null, phone: null } };

  it("walks the partner's steps in order", () => {
    expect(nextStep({ status: "PICKUP_ASSIGNED", ...mePickup }, ME)).toBe("picked-up");
    expect(nextStep({ status: "PICKED_UP", ...mePickup }, ME)).toBe("at-workshop");
    expect(nextStep({ status: "DELIVERY_ASSIGNED", ...meDelivery }, ME)).toBe("out-for-delivery");
    expect(nextStep({ status: "OUT_FOR_DELIVERY", ...meDelivery }, ME)).toBe("delivered");
  });

  it("has nothing to do while the workshop has the clothes, or once it is finished", () => {
    for (const status of ["PENDING", "PROCESSING", "READY_FOR_DELIVERY", "DELIVERED", "CANCELLED"] as const) {
      expect(nextStep({ status, ...mePickup }, ME)).toBeNull();
    }
  });

  it("only offers a step on the partner's own leg", () => {
    // Someone else did the pickup: dropping it at the workshop is theirs.
    expect(nextStep({ status: "PICKED_UP", pickupDriver: { id: OTHER, name: null, phone: null }, deliveryDriver: null }, ME)).toBeNull();
    // I did the pickup, but the delivery went to someone else.
    expect(
      nextStep(
        { status: "OUT_FOR_DELIVERY", pickupDriver: { id: ME, name: null, phone: null }, deliveryDriver: { id: OTHER, name: null, phone: null } },
        ME,
      ),
    ).toBeNull();
    expect(nextStep({ status: "DELIVERY_ASSIGNED", pickupDriver: null, deliveryDriver: null }, ME)).toBeNull();
  });
});

describe("legOf", () => {
  it("is pickup until the workshop, delivery after", () => {
    expect(legOf("PICKUP_ASSIGNED")).toBe("PICKUP");
    expect(legOf("PICKED_UP")).toBe("PICKUP");
    expect(legOf("DELIVERY_ASSIGNED")).toBe("DELIVERY");
    expect(legOf("OUT_FOR_DELIVERY")).toBe("DELIVERY");
    expect(legOf("PROCESSING")).toBeNull();
  });
});

describe("legWindow and legAddress", () => {
  const o = (status: Parameters<typeof legOf>[0]) =>
    order({
      status,
      pickupDate: "2026-11-28",
      deliveryDate: "2026-11-30",
      pickupAddress: address({ area: "Banjara Hills" }),
      deliveryAddress: address({ area: "Jubilee Hills" }),
    });

  it("follows the pickup until the workshop, then the delivery", () => {
    expect(legWindow(o("PICKED_UP")).date).toBe("2026-11-28");
    expect(legAddress(o("PICKUP_ASSIGNED")).area).toBe("Banjara Hills");
    expect(legWindow(o("OUT_FOR_DELIVERY")).date).toBe("2026-11-30");
    expect(legAddress(o("DELIVERY_ASSIGNED")).area).toBe("Jubilee Hills");
  });

  it("shows the delivery on a delivered order and the pickup while at the workshop", () => {
    expect(legAddress(o("DELIVERED")).area).toBe("Jubilee Hills");
    expect(legAddress(o("PROCESSING")).area).toBe("Banjara Hills");
  });
});

describe("splitSections", () => {
  it("puts assigned and picked-up orders under Pickups, assigned and out-for-delivery under Deliveries", () => {
    const tasks = [
      order({ id: "a", status: "PICKUP_ASSIGNED" }),
      order({ id: "b", status: "PICKED_UP" }),
      order({ id: "c", status: "DELIVERY_ASSIGNED" }),
      order({ id: "d", status: "OUT_FOR_DELIVERY" }),
      order({ id: "e", status: "PROCESSING" }),
    ];
    const { pickups, deliveries } = splitSections(tasks);
    expect(pickups.map((o) => o.id).sort()).toEqual(["a", "b"]);
    expect(deliveries.map((o) => o.id).sort()).toEqual(["c", "d"]);
  });

  it("orders each list by the leg's own date and slot", () => {
    const tasks = [
      order({ id: "late", pickupDate: "2026-12-01", pickupSlot: "MORNING" }),
      order({ id: "evening", pickupDate: "2026-11-30", pickupSlot: "EVENING" }),
      order({ id: "morning", pickupDate: "2026-11-30", pickupSlot: "MORNING" }),
      order({ id: "noon", pickupDate: "2026-11-30", pickupSlot: "NOON" }),
      // A delivery is placed by its delivery window, not its old pickup window.
      order({ id: "d2", status: "DELIVERY_ASSIGNED", pickupDate: "2026-11-01", deliveryDate: "2026-12-05", deliverySlot: "NOON" }),
      order({ id: "d1", status: "OUT_FOR_DELIVERY", pickupDate: "2026-11-20", deliveryDate: "2026-11-30", deliverySlot: "EVENING" }),
    ];
    const { pickups, deliveries } = splitSections(tasks);
    expect(pickups.map((o) => o.id)).toEqual(["morning", "noon", "evening", "late"]);
    expect(deliveries.map((o) => o.id)).toEqual(["d1", "d2"]);
  });

  it("does not change the list it was given", () => {
    const tasks = [order({ id: "b", pickupSlot: "EVENING" }), order({ id: "a", pickupSlot: "MORNING" })];
    splitSections(tasks);
    expect(tasks.map((o) => o.id)).toEqual(["b", "a"]);
  });
});

describe("addresses", () => {
  it("shows the locality, not the house", () => {
    expect(areaLine(address())).toBe("Banjara Hills, Hyderabad");
    expect(areaLine(address({ area: null }))).toBe("Hyderabad");
  });

  it("navigates to the pin when there is one, else to the address text", () => {
    expect(directionsUrl(address())).toBe("https://www.google.com/maps/dir/?api=1&destination=17.4126%2C78.4482");
    expect(directionsUrl(address({ latitude: null, longitude: null, formatted: "Road 12, Hyderabad" }))).toBe(
      "https://www.google.com/maps/dir/?api=1&destination=Road%2012%2C%20Hyderabad",
    );
  });
});

describe("quantitiesByUnit", () => {
  it("adds pieces to pieces and never kilograms to pieces", () => {
    expect(
      quantitiesByUnit([
        { unit: "PIECE", quantity: 3 },
        { unit: "KG", quantity: 2 },
        { unit: "PIECE", quantity: 2 },
      ]),
    ).toEqual([
      { unit: "PIECE", quantity: 5 },
      { unit: "KG", quantity: 2 },
    ]);
  });
});

describe("pickupBlock", () => {
  const intake = { count: 2, note: null, photoUrls: ["https://cdn.test/intake/a.webp"], photoKeys: ["intake/a.webp"], recordedAt: "2026-12-02T08:00:00.000Z" };
  const request = (status: "PENDING_CUSTOMER" | "DECLINED") => ({
    id: "adj",
    status,
    reason: "",
    oldTotalPaise: 3000,
    newTotalPaise: 4500,
    subtotalPaise: 4500,
    discountPaise: 0,
    deliveryFeePaise: 0,
    expressFeePaise: 0,
    itemsBefore: [],
    itemsAfter: [],
    expiresAt: "2026-12-02T20:00:00.000Z",
    decidedAt: null,
    createdAt: "2026-12-02T08:00:00.000Z",
  });

  it("waits for a photo first, then the customer's OK, then unsaved item changes", () => {
    expect(pickupBlock(order(), false)).toBe("photo");
    expect(pickupBlock(order({ intake: { ...intake, photoUrls: [] } }), false)).toBe("photo");
    expect(pickupBlock(order({ intake, adjustments: [request("PENDING_CUSTOMER")] }), false)).toBe("approval");
    expect(pickupBlock(order({ intake, adjustments: [request("DECLINED")] }), true)).toBe("draft");
    expect(pickupBlock(order({ intake, adjustments: [request("DECLINED")] }), false)).toBeNull();
  });

  it("finds only a request still waiting for the customer", () => {
    expect(pendingRequest(order())).toBeNull();
    expect(pendingRequest(order({ adjustments: [request("DECLINED")] }))).toBeNull();
    expect(pendingRequest(order({ adjustments: [request("PENDING_CUSTOMER")] }))?.id).toBe("adj");
  });
});
