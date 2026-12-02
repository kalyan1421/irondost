import { screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { describe, expect, it, vi } from "vitest";
import { en } from "@/i18n/en";
import type { DriverOrder } from "@/lib/api/types";
import { ME, order } from "@/lib/test-fixtures";
import { apiError, mockApi, renderWithProviders, spyInvalidations } from "@/test/harness";
import OrderPage from "./page";

vi.mock("next/navigation", () => ({
  useSearchParams: () => new URLSearchParams("id=o1"),
  useRouter: () => ({ push: vi.fn(), replace: vi.fn() }),
}));
vi.mock("@/lib/auth/auth-provider", () => ({ useAuth: () => ({ user: { id: ME } }) }));

const outForDelivery = (over: Partial<DriverOrder> = {}) =>
  order({ status: "OUT_FOR_DELIVERY", deliveryDriver: { id: ME, name: "Ravi", phone: null }, ...over });

/** An order with one saved photo of the clothes, as the partner app saves it at the door. */
const PHOTOGRAPHED: DriverOrder["intake"] = {
  count: 2,
  note: null,
  photoUrls: ["https://cdn.test/intake/k1.webp"],
  photoKeys: ["intake/k1.webp"],
  recordedAt: "2026-12-02T08:00:00.000Z",
};

const SHIRT = { id: "l1", catalogItemId: "shirt", name: "Shirt", unit: "PIECE" as const, unitPricePaise: 1500, quantity: 2, lineTotalPaise: 3000 };

/** At the door: photographed, 2 shirts for ₹30, revision 4. */
const atDoor = (over: Partial<DriverOrder> = {}) =>
  order({ intake: PHOTOGRAPHED, items: [SHIRT], subtotalPaise: 3000, totalPaise: 3000, amountDuePaise: 3000, revision: 4, adjustments: [], ...over });

const quoteOf = (oldTotalPaise: number, newTotalPaise: number) => ({
  revision: 4,
  oldTotalPaise,
  newTotalPaise,
  subtotalPaise: newTotalPaise,
  discountPaise: 0,
  deliveryFeePaise: 0,
  oldDeliveryFeePaise: 0,
  expressFeePaise: 0,
  oldExpressFeePaise: 0,
  lines: [],
  requiresApproval: newTotalPaise > oldTotalPaise,
});

const HANDOVER = { key: "delivery/k1.webp", url: "https://cdn.test/delivery/k1.webp" };

/** In the Delivered sheet: takes the handover photo, then goes on to the code. */
async function takeHandoverPhoto(user: ReturnType<typeof userEvent.setup>) {
  await user.upload(screen.getByLabelText(en.deliver.takePhoto), new File(["jpeg"], "door.jpg", { type: "image/jpeg" }));
  await waitFor(() => expect(screen.getByRole("button", { name: en.deliver.next })).toBeEnabled());
  await user.click(screen.getByRole("button", { name: en.deliver.next }));
}

/** After a step the order, the active and history lists and the day's totals must all refresh. */
const STEP_REFRESHES = [["tasks", "active"], ["tasks", "history"], ["summary"]].map((k) => JSON.stringify(k));

describe("Order page steps", () => {
  it("Picked up: confirms, sends the call, refreshes the lists and says it is done", async () => {
    const api = mockApi({
      "GET /driver/orders/o1": () => order({ intake: PHOTOGRAPHED }),
      "GET /config": () => ({ supportPhone: "" }),
      "POST /driver/orders/o1/picked-up": () => order({ status: "PICKED_UP" }),
    });
    const { queryClient } = renderWithProviders(<OrderPage />);
    const invalidated = spyInvalidations(queryClient);
    const user = userEvent.setup();

    await user.click(await screen.findByRole("button", { name: en.steps["picked-up"] }));
    expect(screen.getByRole("dialog", { name: en.steps["picked-up"] })).toHaveTextContent("Picked up order ID001042 from the customer?");
    await user.click(screen.getByRole("button", { name: en.steps.confirmYes }));

    expect(await screen.findByText(en.steps.done["picked-up"])).toBeInTheDocument();
    expect(api.sent("POST", "/driver/orders/o1/picked-up")).toHaveLength(1);
    expect(invalidated).toEqual(expect.arrayContaining(STEP_REFRESHES));
    // The page now offers the next step from the order the API returned.
    expect(screen.getByRole("button", { name: en.steps["at-workshop"] })).toBeInTheDocument();
  });

  it("a refused step shows why and re-reads the order", async () => {
    const api = mockApi({
      "GET /driver/orders/o1": () => order(),
      "POST /driver/orders/o1/picked-up": () => apiError(409, "INVALID_TRANSITION", "Cannot move"),
    });
    renderWithProviders(<OrderPage />);
    const user = userEvent.setup();

    await user.click(await screen.findByRole("button", { name: en.steps["picked-up"] }));
    await user.click(screen.getByRole("button", { name: en.steps.confirmYes }));

    expect(await screen.findByRole("alert")).toHaveTextContent(en.errors.INVALID_TRANSITION);
    await waitFor(() => expect(api.sent("GET", "/driver/orders/o1").length).toBeGreaterThanOrEqual(2));
  });

  it("Delivered: the right code goes to the API and the delivery completes", async () => {
    const api = mockApi({
      "GET /driver/orders/o1": () => outForDelivery(),
      "POST /driver/uploads/delivery-photos": () => HANDOVER,
      "POST /driver/orders/o1/delivered": () => outForDelivery({ status: "DELIVERED" }),
    });
    const { queryClient } = renderWithProviders(<OrderPage />);
    const invalidated = spyInvalidations(queryClient);
    const user = userEvent.setup();

    await user.click(await screen.findByRole("button", { name: en.steps.delivered }));
    // The photo comes first: no code box until one has uploaded.
    expect(screen.queryByLabelText(en.deliver.codeLabel)).not.toBeInTheDocument();
    await takeHandoverPhoto(user);
    await user.type(screen.getByLabelText(en.deliver.codeLabel), "4821{Enter}");

    expect(await screen.findByText(en.steps.done.delivered)).toBeInTheDocument();
    expect(api.sent("POST", "/driver/uploads/delivery-photos")).toHaveLength(1);
    expect(api.sent("POST", "/driver/orders/o1/delivered").map((r) => r.body)).toEqual([{ code: "4821", photoKeys: [HANDOVER.key] }]);
    expect(invalidated).toEqual(expect.arrayContaining([...STEP_REFRESHES, JSON.stringify(["cash"]), JSON.stringify(["route"])]));
    expect(screen.queryByRole("dialog")).not.toBeInTheDocument();
  });

  it("Delivered with a wrong code: the error shows, nothing completes, and the order is re-read", async () => {
    const api = mockApi({
      "GET /driver/orders/o1": () => outForDelivery(),
      "POST /driver/orders/o1/delivered": () =>
        apiError(422, "DELIVERY_CODE_WRONG", "That code is not right.", { attemptsLeft: 4 }),
      "POST /driver/uploads/delivery-photos": () => HANDOVER,
    });
    renderWithProviders(<OrderPage />);
    const user = userEvent.setup();

    await user.click(await screen.findByRole("button", { name: en.steps.delivered }));
    await takeHandoverPhoto(user);
    await user.type(screen.getByLabelText(en.deliver.codeLabel), "1111{Enter}");

    expect(await screen.findByRole("alert")).toHaveTextContent("Wrong code. 4 tries left.");
    expect(screen.queryByText(en.steps.done.delivered)).not.toBeInTheDocument();
    expect(screen.getByRole("dialog", { name: en.deliver.codeTitle })).toBeInTheDocument();
    await waitFor(() => expect(api.sent("GET", "/driver/orders/o1").length).toBeGreaterThanOrEqual(2));
  });

  it("a locked code hides the Delivered button and shows the shop's number from settings", async () => {
    mockApi({
      "GET /driver/orders/o1": () => outForDelivery({ deliveryCodeLocked: true }),
      "GET /config": () => ({ supportPhone: "90000 11111" }),
    });
    renderWithProviders(<OrderPage />);

    expect(await screen.findByRole("alert")).toHaveTextContent(en.deliver.locked);
    expect(screen.queryByRole("button", { name: en.steps.delivered })).not.toBeInTheDocument();
    expect(await screen.findByRole("link", { name: /Call the shop · 90000 11111/ })).toBeInTheDocument();
  });

  it("falls back to the shop's own number when settings have none", async () => {
    mockApi({
      "GET /driver/orders/o1": () => outForDelivery({ deliveryCodeLocked: true }),
      "GET /config": () => ({ supportPhone: "" }),
    });
    renderWithProviders(<OrderPage />);
    expect(await screen.findByRole("link", { name: /Call the shop · 79934 34932/ })).toBeInTheDocument();
  });
});

describe("Order page: the pickup at the door", () => {
  it("needs a photo before Picked up: the button waits, and a photo uploads and saves at once", async () => {
    const photographed = atDoor();
    const api = mockApi({
      "GET /driver/orders/o1": () => atDoor({ intake: null }),
      "POST /driver/uploads/pickup-photos": () => ({ key: "intake/k1.webp", url: "https://cdn.test/intake/k1.webp" }),
      "PUT /driver/orders/o1/pickup-photos": () => photographed,
      "POST /driver/orders/o1/picked-up": () => apiError(409, "PICKUP_PHOTOS_REQUIRED", "Add at least one photo"),
    });
    renderWithProviders(<OrderPage />);
    const user = userEvent.setup();

    const button = await screen.findByRole("button", { name: en.steps["picked-up"] });
    expect(button).toHaveAttribute("aria-disabled", "true");
    expect(screen.getByText(en.pickup.blockedPhoto)).toBeInTheDocument();

    // Pressed anyway: the request still goes and the API's reason shows.
    await user.click(button);
    await user.click(screen.getByRole("button", { name: en.steps.confirmYes }));
    expect(await screen.findByText(en.errors.PICKUP_PHOTOS_REQUIRED)).toBeInTheDocument();
    expect(api.sent("POST", "/driver/orders/o1/picked-up")).toHaveLength(1);

    await user.upload(screen.getByLabelText(en.pickup.addPhoto), new File(["jpeg"], "clothes.jpg", { type: "image/jpeg" }));

    expect(await screen.findByRole("img", { name: en.pickup.photo(1) })).toHaveAttribute("src", "https://cdn.test/intake/k1.webp");
    expect(api.sent("POST", "/driver/uploads/pickup-photos")).toHaveLength(1);
    expect(api.sent("PUT", "/driver/orders/o1/pickup-photos").map((r) => r.body)).toEqual([{ photoKeys: ["intake/k1.webp"] }]);
    await waitFor(() => expect(screen.getByRole("button", { name: en.steps["picked-up"] })).not.toHaveAttribute("aria-disabled"));
    expect(screen.queryByText(en.pickup.blockedPhoto)).not.toBeInTheDocument();
  });

  it("a failed upload says so on its tile and can be tried again", async () => {
    let fail = true;
    const api = mockApi({
      "GET /driver/orders/o1": () => atDoor({ intake: null }),
      "POST /driver/uploads/pickup-photos": () =>
        fail ? apiError(500, "SERVER") : { key: "intake/k1.webp", url: "https://cdn.test/intake/k1.webp" },
      "PUT /driver/orders/o1/pickup-photos": () => atDoor(),
    });
    renderWithProviders(<OrderPage />);
    const user = userEvent.setup();

    await user.upload(await screen.findByLabelText(en.pickup.addPhoto), new File(["jpeg"], "clothes.jpg", { type: "image/jpeg" }));
    expect(await screen.findByText(en.pickup.uploadFailed)).toBeInTheDocument();
    expect(api.sent("PUT", "/driver/orders/o1/pickup-photos")).toHaveLength(0);

    fail = false;
    await user.click(screen.getByRole("button", { name: en.pickup.retryPhoto(1) }));
    expect(await screen.findByRole("img", { name: en.pickup.photo(1) })).toBeInTheDocument();
    expect(screen.queryByText(en.pickup.uploadFailed)).not.toBeInTheDocument();
  });

  it("a higher total waits for the customer's OK and blocks Picked up; a decline keeps the original items", async () => {
    let current = atDoor();
    const waiting = atDoor({
      revision: 5,
      adjustments: [
        {
          id: "adj1",
          status: "PENDING_CUSTOMER",
          reason: "Item count updated after collection",
          oldTotalPaise: 3000,
          newTotalPaise: 4500,
          subtotalPaise: 4500,
          discountPaise: 0,
          deliveryFeePaise: 0,
          expressFeePaise: 0,
          itemsBefore: [{ ...SHIRT }],
          itemsAfter: [{ ...SHIRT, quantity: 3, lineTotalPaise: 4500 }],
          expiresAt: "2026-12-02T20:00:00.000Z",
          decidedAt: null,
          createdAt: "2026-12-02T08:00:00.000Z",
        },
      ],
    });
    const api = mockApi({
      "GET /driver/orders/o1": () => current,
      "POST /driver/orders/o1/items/quote": () => quoteOf(3000, 4500),
      "PUT /driver/orders/o1/items": () => {
        current = waiting;
        return waiting;
      },
    });
    const { queryClient } = renderWithProviders(<OrderPage />);
    const user = userEvent.setup();

    await user.click(await screen.findByRole("button", { name: en.pickup.more("Shirt") }));
    expect(await screen.findByText(en.pickup.newTotal("₹45"))).toBeInTheDocument();
    expect(screen.getByText(en.pickup.needsOk)).toBeInTheDocument();
    // Unsaved changes hold the button too.
    expect(screen.getByText(en.pickup.blockedDraft)).toBeInTheDocument();
    await user.click(screen.getByRole("button", { name: en.pickup.saveItems }));

    expect(await screen.findByText(en.pickup.waiting("₹45", "₹30"))).toBeInTheDocument();
    expect(api.sent("PUT", "/driver/orders/o1/items").map((r) => r.body)).toEqual([
      { items: [{ catalogItemId: "shirt", quantity: 3 }], expectedRevision: 4 },
    ]);
    expect(screen.getByText(en.pickup.blockedApproval)).toBeInTheDocument();
    expect(screen.getByRole("button", { name: en.steps["picked-up"] })).toHaveAttribute("aria-disabled", "true");
    expect(screen.queryByRole("button", { name: en.pickup.more("Shirt") })).not.toBeInTheDocument();

    // The customer declines; the realtime order event refreshes the order.
    current = atDoor({ revision: 5, adjustments: [{ ...waiting.adjustments![0], status: "DECLINED", decidedAt: "2026-12-02T08:05:00.000Z" }] });
    await queryClient.invalidateQueries({ queryKey: ["order", "o1"] });

    expect(await screen.findByText(en.pickup.kept)).toBeInTheDocument();
    expect(screen.queryByText(en.pickup.waiting("₹45", "₹30"))).not.toBeInTheDocument();
    expect(screen.getByText("2 items")).toBeInTheDocument();
    await waitFor(() => expect(screen.getByRole("button", { name: en.steps["picked-up"] })).not.toHaveAttribute("aria-disabled"));
  });

  it("a lower total saves at once and says the items were updated", async () => {
    const api = mockApi({
      "GET /driver/orders/o1": () => atDoor(),
      "POST /driver/orders/o1/items/quote": () => quoteOf(3000, 1500),
      "PUT /driver/orders/o1/items": () =>
        atDoor({ revision: 5, items: [{ ...SHIRT, quantity: 1, lineTotalPaise: 1500 }], subtotalPaise: 1500, totalPaise: 1500 }),
    });
    renderWithProviders(<OrderPage />);
    const user = userEvent.setup();

    await user.click(await screen.findByRole("button", { name: en.pickup.less("Shirt") }));
    expect(await screen.findByText(en.pickup.newTotal("₹15"))).toBeInTheDocument();
    expect(screen.queryByText(en.pickup.needsOk)).not.toBeInTheDocument();
    await user.click(screen.getByRole("button", { name: en.pickup.saveItems }));

    expect(await screen.findByText(en.pickup.itemsUpdated)).toBeInTheDocument();
    expect(api.sent("PUT", "/driver/orders/o1/items").map((r) => r.body)).toEqual([
      { items: [{ catalogItemId: "shirt", quantity: 1 }], expectedRevision: 4 },
    ]);
    expect(screen.queryByText(en.pickup.blockedDraft)).not.toBeInTheDocument();
    expect(screen.getByRole("button", { name: en.steps["picked-up"] })).not.toHaveAttribute("aria-disabled");
  });

  it("adds an item from the price list, active items only", async () => {
    mockApi({
      "GET /driver/orders/o1": () => atDoor(),
      "GET /catalog": () => [
        {
          id: "c1", name: "Ironing", slug: "ironing", imageUrl: null, sortOrder: 0, isActive: true, turnaroundHours: 48, customTurnaroundHours: null, expressAllowed: true,
          items: [
            { id: "saree", categoryId: "c1", name: "Saree", description: null, unit: "PIECE", pricePaise: 4000, offerPricePaise: null, effectivePricePaise: 4000, imageUrl: null, sortOrder: 0, isActive: true },
            { id: "old", categoryId: "c1", name: "Old item", description: null, unit: "PIECE", pricePaise: 100, offerPricePaise: null, effectivePricePaise: 100, imageUrl: null, sortOrder: 1, isActive: false },
          ],
        },
      ],
      "POST /driver/orders/o1/items/quote": () => quoteOf(3000, 7000),
    });
    renderWithProviders(<OrderPage />);
    const user = userEvent.setup();

    await user.click(await screen.findByRole("button", { name: en.pickup.addItem }));
    const sheet = await screen.findByRole("dialog", { name: en.pickup.addItemTitle });
    expect(await within(sheet).findByRole("button", { name: en.pickup.addThis("Saree", "₹40") })).toBeInTheDocument();
    expect(within(sheet).queryByText("Old item")).not.toBeInTheDocument();
    await user.click(within(sheet).getByRole("button", { name: en.pickup.addThis("Saree", "₹40") }));

    expect(screen.queryByRole("dialog")).not.toBeInTheDocument();
    expect(screen.getByRole("button", { name: en.pickup.more("Saree") })).toBeInTheDocument();
    expect(await screen.findByText(en.pickup.newTotal("₹70"))).toBeInTheDocument();
  });
});
