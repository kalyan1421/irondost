import { screen, waitFor, within } from "@testing-library/react";
import { describe, expect, it } from "vitest";
import { apiError, onApi, sent } from "@/test/api";
import { makeOrder } from "@/test/fixtures";
import { renderWithApi } from "@/test/render";
import { DeliverWithDuesButton } from "./deliver-with-dues";
import { DuesBanner } from "./dues-banner";
import { OrderActions } from "./order-actions";

const URL = "/v1/admin/orders/ord_1/deliver-with-dues";
const out = makeOrder({ status: "OUT_FOR_DELIVERY", allowedNextStatuses: ["DELIVERED"], amountDuePaise: 24_800 });

async function open(order = out) {
  const view = renderWithApi(<DeliverWithDuesButton order={order} />);
  await view.user.click(screen.getByRole("button", { name: "Deliver with dues" }));
  const dialog = await screen.findByRole("dialog", { name: "Deliver with ₹248 due?" });
  return { ...view, dialog, submit: within(dialog).getByRole("button", { name: "Deliver with dues" }) };
}

describe("deliver with dues", () => {
  it("only offers it when out for delivery with money due", () => {
    const { rerender } = renderWithApi(<DeliverWithDuesButton order={makeOrder({ status: "PROCESSING", amountDuePaise: 6000 })} />);
    expect(screen.queryByRole("button", { name: "Deliver with dues" })).not.toBeInTheDocument();
    rerender(<DeliverWithDuesButton order={makeOrder({ status: "OUT_FOR_DELIVERY", amountDuePaise: 0 })} />);
    expect(screen.queryByRole("button", { name: "Deliver with dues" })).not.toBeInTheDocument();
  });

  it("sits next to the ordinary Mark delivered action", () => {
    renderWithApi(<OrderActions order={out} />);
    expect(screen.getByRole("button", { name: "Deliver with dues" })).toBeInTheDocument();
    expect(screen.getByRole("button", { name: "Mark delivered" })).toBeInTheDocument();
  });

  it("needs a reason, and the delivery code or a reason for going without it", async () => {
    const { user, dialog, submit } = await open();
    expect(submit).toBeDisabled();
    await user.type(within(dialog).getByLabelText("Why is money still due?"), "Will pay Friday");
    expect(submit).toBeDisabled(); // no code and no reason for going without it
    await user.type(within(dialog).getByLabelText("Deliver without code: reason"), "Code lost");
    expect(submit).toBeEnabled();
  });

  it("sends the reason and the code", async () => {
    onApi("POST /v1/admin/orders/:id/deliver-with-dues", { body: { ...out, status: "DELIVERED" } });
    const { user, dialog, submit } = await open();
    await user.type(within(dialog).getByLabelText("Why is money still due?"), "Will pay Friday");
    await user.type(within(dialog).getByLabelText("Customer's delivery code"), "48210");
    expect(within(dialog).queryByLabelText("Deliver without code: reason")).not.toBeInTheDocument();
    await user.click(submit);
    await waitFor(() => expect(sent("POST", URL)).toHaveLength(1));
    expect(sent("POST", URL)[0].body).toEqual({ reason: "Will pay Friday", code: "4821" });
    expect(await screen.findByText("Order ID-1001 delivered with ₹248 due")).toBeInTheDocument();
  });

  it("sends the no-code reason when there is no code, and shows a wrong-code refusal", async () => {
    onApi("POST /v1/admin/orders/:id/deliver-with-dues", apiError(422, "DELIVERY_CODE_WRONG", "That code is not right."));
    const { user, dialog, submit } = await open();
    await user.type(within(dialog).getByLabelText("Why is money still due?"), "Will pay Friday");
    await user.type(within(dialog).getByLabelText("Deliver without code: reason"), "Code lost");
    await user.click(submit);
    await waitFor(() => expect(sent("POST", URL)[0]?.body).toEqual({ reason: "Will pay Friday", withoutCodeReason: "Code lost" }));
    expect(await screen.findByText("That code is not right.")).toBeInTheDocument();
  });
});

describe("dues banner", () => {
  const owing = makeOrder({ status: "DELIVERED", dueState: "DUE_AFTER_DELIVERY", amountDuePaise: 24_800, deliveredAt: "2026-12-03T10:00:00.000Z" });

  it("shows what is due with the ways to settle it", async () => {
    onApi("GET /v1/admin/orders/:id/payments", { body: [] });
    renderWithApi(<DuesBanner order={owing} />);
    expect(screen.getByText("₹248 still due after delivery")).toBeInTheDocument();
    expect(screen.getByRole("button", { name: "Record cash" })).toBeInTheDocument();
    expect(screen.getByRole("button", { name: "Waive dues" })).toBeInTheDocument();
  });

  it("shows who let it go instead, once waived", () => {
    onApi("GET /v1/admin/orders/:id/payments", { body: [] });
    renderWithApi(<DuesBanner order={makeOrder({ ...owing, duesWaivedAt: "2026-12-05T10:00:00.000Z", duesWaivedReason: "Paid by phone" })} />);
    expect(screen.getByText("Dues waived on 5 Dec 2026")).toBeInTheDocument();
    expect(screen.getByText("“Paid by phone”")).toBeInTheDocument();
    expect(screen.queryByRole("button", { name: "Waive dues" })).not.toBeInTheDocument();
  });

  it("shows nothing for an order that owes nothing after delivery", () => {
    onApi("GET /v1/admin/orders/:id/payments", { body: [] });
    const { container } = renderWithApi(<DuesBanner order={makeOrder({ dueState: "PAY_AT_DELIVERY" })} />);
    expect(container.querySelector("[role=status]")).toBeNull();
  });
});
