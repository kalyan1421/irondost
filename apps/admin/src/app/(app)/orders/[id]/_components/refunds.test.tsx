import { screen, waitFor } from "@testing-library/react";
import { describe, expect, it, vi } from "vitest";
import { apiError, held, onApi, sent } from "@/test/api";
import { makeOrder, makePayment } from "@/test/fixtures";
import { renderWithApi } from "@/test/render";
import { RefundButton, RefundDueBanner } from "./refunds";

const REFUNDS = "/v1/admin/orders/ord_1/refunds";
const NOTE = "Sorry we could not pick up your clothes.";

/** Paid ₹60 online for an order that was then cancelled. */
const paidOnline = makeOrder({
  status: "CANCELLED",
  paymentMethod: "ONLINE",
  paymentStatus: "PAID",
  paidPaise: 6000,
  refundablePaise: 6000,
  amountDuePaise: 0,
});

function stubPayments(payments = [makePayment()]) {
  onApi("GET /v1/admin/orders/:id/payments", { body: payments });
}

async function openDialog(order = paidOnline) {
  const view = renderWithApi(<RefundButton order={order} />);
  await view.user.click(screen.getByRole("button", { name: "Refund" }));
  return view;
}

describe("refunds", () => {
  it("offers no refund when nothing is refundable", () => {
    renderWithApi(<RefundButton order={makeOrder({ refundablePaise: 0 })} />);
    expect(screen.queryByRole("button", { name: /refund/i })).not.toBeInTheDocument();
  });

  it("shows the refund-due banner for a cancelled, paid order", () => {
    renderWithApi(<RefundDueBanner order={{ ...paidOnline, refundedPaise: 1000, refundablePaise: 5000 }} />);
    expect(screen.getByText("Paid ₹60 but cancelled. Refund due.")).toBeInTheDocument();
    expect(screen.getByText("₹10 refunded so far · ₹50 still to refund")).toBeInTheDocument();
  });

  it("defaults to Razorpay for an online payment and sends amount, method and note", async () => {
    stubPayments();
    onApi("POST /v1/admin/orders/:id/refunds", { body: paidOnline });
    const { user, queryClient } = await openDialog();
    const invalidate = vi.spyOn(queryClient, "invalidateQueries");

    expect(screen.getByText(/₹60 paid · up to ₹60 can be refunded/)).toBeInTheDocument();
    expect(await screen.findByRole("radio", { name: /Razorpay/ })).toBeChecked();
    expect(screen.getByLabelText("Amount (₹)")).toHaveValue("60");

    await user.type(screen.getByLabelText("Note to the customer"), NOTE);
    await user.click(screen.getByRole("button", { name: "Refund ₹60" }));

    await waitFor(() => expect(sent("POST", REFUNDS)).toHaveLength(1));
    expect(sent("POST", REFUNDS)[0].body).toEqual({ amountPaise: 6000, method: "RAZORPAY", note: NOTE });
    expect(await screen.findByText("Refund of ₹60 started")).toBeInTheDocument();
    // The payments ledger lists refunds too.
    expect(invalidate).toHaveBeenCalledWith({ queryKey: ["ledger"] });
  });

  it("caps a Razorpay refund at what was paid online and lets staff refund the rest in cash", async () => {
    // ₹40 online + ₹20 cash: staff must choose how to refund.
    stubPayments([makePayment({ amountPaise: 4000 }), makePayment({ id: "pay_2", provider: "CASH", amountPaise: 2000, razorpayPaymentId: null })]);
    onApi("POST /v1/admin/orders/:id/refunds", { body: paidOnline });
    const { user } = await openDialog();

    const razorpay = await screen.findByRole("radio", { name: /Razorpay/ });
    expect(razorpay).not.toBeChecked();
    expect(screen.getByRole("radio", { name: /Cash returned/ })).not.toBeChecked();

    await user.type(screen.getByLabelText("Note to the customer"), NOTE);
    expect(screen.getByRole("button", { name: /^Refund/ })).toBeDisabled();

    await user.click(razorpay);
    expect(screen.getByText("Only ₹40 was paid online. Refund the rest by cash or bank transfer.")).toBeInTheDocument();
    expect(screen.getByRole("button", { name: /^Refund/ })).toBeDisabled();

    await user.click(screen.getByRole("radio", { name: /Cash returned/ }));
    await user.click(screen.getByRole("button", { name: "Refund ₹60" }));
    await waitFor(() => expect(sent("POST", REFUNDS)).toHaveLength(1));
    expect(sent("POST", REFUNDS)[0].body).toEqual({ amountPaise: 6000, method: "CASH", note: NOTE });
  });

  it("rejects an amount above the refundable total and a too-short note", async () => {
    stubPayments();
    const { user } = await openDialog();
    await screen.findByRole("radio", { name: /Razorpay/ });

    const amount = screen.getByLabelText("Amount (₹)");
    await user.clear(amount);
    await user.type(amount, "61");
    expect(screen.getByText("Enter an amount up to ₹60.")).toBeInTheDocument();

    await user.clear(amount);
    await user.type(amount, "60");
    await user.type(screen.getByLabelText("Note to the customer"), "ok");
    expect(screen.getByText("Write at least 3 characters.")).toBeInTheDocument();
    expect(screen.getByRole("button", { name: /^Refund/ })).toBeDisabled();
    expect(sent("POST", REFUNDS)).toHaveLength(0);
  });

  it("shows the API's refusal and keeps the dialog open", async () => {
    stubPayments();
    onApi("POST /v1/admin/orders/:id/refunds", apiError(409, "REFUND_IN_PROGRESS", "A refund for this order is already being processed."));
    const { user } = await openDialog();
    await screen.findByRole("radio", { name: /Razorpay/ });

    await user.type(screen.getByLabelText("Note to the customer"), NOTE);
    await user.click(screen.getByRole("button", { name: "Refund ₹60" }));

    expect(await screen.findByText("A refund for this order is already being processed.")).toBeInTheDocument();
    expect(screen.getByRole("dialog", { name: "Refund ID-1001" })).toBeInTheDocument();
    expect(screen.getByRole("button", { name: "Refund ₹60" })).toBeEnabled();
  });

  it("sends one refund however often the button is pressed", async () => {
    stubPayments();
    const reply = held({ body: paidOnline });
    onApi("POST /v1/admin/orders/:id/refunds", reply.handler);
    const { user } = await openDialog();
    await screen.findByRole("radio", { name: /Razorpay/ });
    await user.type(screen.getByLabelText("Note to the customer"), NOTE);

    const button = screen.getByRole("button", { name: "Refund ₹60" });
    await user.click(button);
    await user.click(button);
    await user.keyboard("{Enter}");

    expect(await screen.findByRole("button", { name: "Refunding…" })).toBeDisabled();
    expect(sent("POST", REFUNDS)).toHaveLength(1);
    reply.release();
    await waitFor(() => expect(screen.queryByRole("dialog")).not.toBeInTheDocument());
    expect(sent("POST", REFUNDS)).toHaveLength(1);
  });

  it("explains when the payments cannot be loaded instead of loading forever", async () => {
    onApi("GET /v1/admin/orders/:id/payments", apiError(500, "INTERNAL", "Payments are unavailable right now."));
    await openDialog();
    expect(await screen.findByText("Payments are unavailable right now.")).toBeInTheDocument();
    expect(screen.getByRole("button", { name: "Try again" })).toBeInTheDocument();
  });
});
