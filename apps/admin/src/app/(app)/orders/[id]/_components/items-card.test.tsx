import { screen, waitFor, within } from "@testing-library/react";
import { describe, expect, it } from "vitest";
import type { components } from "@/lib/api/schema";
import { apiError, held, onApi, sent, type SentRequest } from "@/test/api";
import { makeCategory, makeItem, makeOrder } from "@/test/fixtures";
import { renderWithApi } from "@/test/render";
import { ItemsCard } from "./items-card";

type Preview = components["schemas"]["ItemEditPreviewDto"];

const ITEMS = "/v1/admin/orders/ord_1/items";
const QUOTE = "/v1/admin/orders/ord_1/items/quote";
const order = makeOrder({ status: "PICKED_UP" }); // 4 shirts at ₹15, revision 3

/** Prices the requested lines at ₹15 each, as the API would. */
function quote(overrides: Partial<Preview> = {}) {
  return (req: SentRequest) => {
    const body = req.body as { items: { catalogItemId: string; quantity: number }[]; expectedRevision: number };
    const subtotal = body.items.reduce((sum, l) => sum + l.quantity * 1500, 0);
    const preview: Preview = {
      revision: body.expectedRevision,
      oldTotalPaise: 6000,
      newTotalPaise: subtotal,
      subtotalPaise: subtotal,
      discountPaise: 0,
      deliveryFeePaise: 0,
      oldDeliveryFeePaise: 0,
      expressFeePaise: 0,
      oldExpressFeePaise: 0,
      requiresApproval: subtotal > 6000,
      lines: body.items.map((l) => ({ ...l, name: "Shirt", unit: "PIECE" as const, unitPricePaise: 1500, lineTotalPaise: l.quantity * 1500 })),
      ...overrides,
    };
    return { body: preview };
  };
}

async function openEditor(o = order) {
  onApi("GET /v1/admin/catalog", { body: [makeCategory({ items: [makeItem(), makeItem({ id: "item_trouser", name: "Trouser" })] })] });
  onApi("POST /v1/admin/orders/:id/items/quote", quote());
  const view = renderWithApi(<ItemsCard order={o} />);
  await view.user.click(screen.getByRole("button", { name: "Edit items" }));
  const dialog = await screen.findByRole("dialog", { name: "Edit items" });
  await within(dialog).findByLabelText("Shirt quantity");
  return { ...view, dialog };
}

describe("items card", () => {
  it("shows the bill, and no editing while a price request waits for the customer", () => {
    renderWithApi(
      <ItemsCard
        order={makeOrder({
          status: "PICKED_UP",
          adjustments: [
            {
              id: "adj_1",
              status: "PENDING_CUSTOMER",
              reason: "2 extra shirts",
              oldTotalPaise: 6000,
              newTotalPaise: 9000,
              subtotalPaise: 9000,
              discountPaise: 0,
              deliveryFeePaise: 0,
              expressFeePaise: 0,
              itemsBefore: [],
              itemsAfter: [],
              expiresAt: "2026-12-01T22:00:00.000Z",
              decidedAt: null,
              createdAt: "2026-12-01T10:00:00.000Z",
            },
          ],
        })}
      />,
    );
    expect(screen.getByText("Shirt")).toBeInTheDocument();
    expect(screen.getByText("Waiting for customer approval")).toBeInTheDocument();
    expect(screen.getByText("₹60 → ₹90 · 2 extra shirts")).toBeInTheDocument();
    expect(screen.queryByRole("button", { name: "Edit items" })).not.toBeInTheDocument();
  });

  it("saves a lower count with the order's revision once the preview is current", async () => {
    onApi("PUT /v1/admin/orders/:id/items", { body: order });
    const { user, dialog } = await openEditor();

    await user.click(within(dialog).getByRole("button", { name: "Fewer Shirt" }));
    expect(await within(dialog).findByText(/Proposed total: ₹45/)).toBeInTheDocument();
    await user.click(within(dialog).getByRole("button", { name: "Save items" }));

    await waitFor(() => expect(sent("PUT", ITEMS)).toHaveLength(1));
    expect(sent("PUT", ITEMS)[0].body).toEqual({ items: [{ catalogItemId: "item_shirt", quantity: 3 }], expectedRevision: 3 });
    expect(sent("POST", QUOTE).at(-1)?.body).toEqual({ items: [{ catalogItemId: "item_shirt", quantity: 3 }], expectedRevision: 3 });
  });

  it("asks for a reason before requesting the customer's approval of a higher bill", async () => {
    onApi("PUT /v1/admin/orders/:id/items", { body: order });
    const { user, dialog } = await openEditor();

    await user.click(within(dialog).getByRole("button", { name: "More Trouser" }));
    expect(await within(dialog).findByText("The accepted total stays unchanged until the customer approves.")).toBeInTheDocument();
    const request = within(dialog).getByRole("button", { name: "Request customer approval" });
    expect(request).toBeDisabled();

    await user.type(within(dialog).getByLabelText("Reason for the changed count"), "1 trouser found at pickup");
    await user.click(request);

    await waitFor(() => expect(sent("PUT", ITEMS)).toHaveLength(1));
    expect(sent("PUT", ITEMS)[0].body).toEqual({
      items: [
        { catalogItemId: "item_shirt", quantity: 4 },
        { catalogItemId: "item_trouser", quantity: 1 },
      ],
      expectedRevision: 3,
      note: "1 trouser found at pickup",
    });
  });

  it("on ORDER_CHANGED shows the current bill and re-quotes against its revision", async () => {
    onApi("PUT /v1/admin/orders/:id/items", apiError(409, "ORDER_CHANGED", "The order changed."));
    onApi("GET /v1/admin/orders/:id", { body: makeOrder({ status: "PICKED_UP", revision: 5, totalPaise: 7500 }) });
    const { user, dialog } = await openEditor();

    await user.click(within(dialog).getByRole("button", { name: "Fewer Shirt" }));
    await within(dialog).findByText(/Proposed total: ₹45/);
    await user.click(within(dialog).getByRole("button", { name: "Save items" }));

    const alert = await within(dialog).findByRole("alert");
    expect(alert).toHaveTextContent("Someone changed this bill while you were editing.");
    expect(await within(alert).findByText("Current accepted total: ₹75")).toBeInTheDocument();
    expect(within(dialog).getByRole("button", { name: "Save items" })).toBeDisabled();

    await user.click(within(alert).getByRole("button", { name: "Review my draft against this bill" }));
    await waitFor(() => expect(sent("POST", QUOTE).at(-1)?.body).toMatchObject({ expectedRevision: 5 }));
    expect(within(dialog).getByLabelText("Shirt quantity")).toHaveValue("3"); // the draft is kept
  });

  it("saves once when Save is pressed twice", async () => {
    const reply = held({ body: order });
    onApi("PUT /v1/admin/orders/:id/items", reply.handler);
    const { user, dialog } = await openEditor();
    await user.click(within(dialog).getByRole("button", { name: "Fewer Shirt" }));
    await within(dialog).findByText(/Proposed total: ₹45/);

    const save = within(dialog).getByRole("button", { name: "Save items" });
    await user.click(save);
    await user.click(save);
    expect(within(dialog).getByRole("button", { name: "Saving…" })).toBeDisabled();
    reply.release();
    await waitFor(() => expect(screen.queryByRole("dialog")).not.toBeInTheDocument());
    expect(sent("PUT", ITEMS)).toHaveLength(1);
  });
});
