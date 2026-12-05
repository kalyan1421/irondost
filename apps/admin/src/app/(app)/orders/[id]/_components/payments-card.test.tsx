import { screen, waitFor, within } from "@testing-library/react";
import { describe, expect, it, vi } from "vitest";
import { apiError, held, onApi, sent } from "@/test/api";
import { makeOrder, makePayment } from "@/test/fixtures";
import { renderWithApi } from "@/test/render";
import { PaymentsCard } from "./payments-card";

const CASH = "/v1/admin/orders/ord_1/payments/cash";
const due = makeOrder({ status: "DELIVERED", amountDuePaise: 6000 });

async function openRecordCash() {
  onApi("GET /v1/admin/orders/:id/payments", { body: [] });
  const view = renderWithApi(<PaymentsCard order={due} />);
  await view.user.click(screen.getByRole("button", { name: "Record cash" }));
  const dialog = await screen.findByRole("dialog", { name: "Record cash payment" });
  return { ...view, dialog };
}

describe("payments card", () => {
  it("shows what was paid, what is due and each captured payment", async () => {
    onApi("GET /v1/admin/orders/:id/payments", {
      body: [makePayment({ amountPaise: 4000 }), makePayment({ id: "pay_failed", status: "FAILED", amountPaise: 9900 })],
    });
    renderWithApi(<PaymentsCard order={makeOrder({ paymentMethod: "ONLINE", paidPaise: 4000, amountDuePaise: 2000 })} />);
    expect(screen.getByText("Online")).toBeInTheDocument();
    expect(await screen.findByText(/pay_rzp_1/)).toBeInTheDocument();
    expect(screen.queryByText("₹99")).not.toBeInTheDocument(); // failed attempts are not money received
  });

  it("records the cash received, defaulting to the amount due", async () => {
    onApi("POST /v1/admin/orders/:id/payments/cash", { body: { ...due, amountDuePaise: 0 } });
    const { user, dialog, queryClient } = await openRecordCash();
    const invalidate = vi.spyOn(queryClient, "invalidateQueries");
    const amount = within(dialog).getByLabelText("Amount received (₹)");
    expect(amount).toHaveValue("60");

    await user.clear(amount);
    await user.type(amount, "45.50");
    await user.click(within(dialog).getByRole("button", { name: "Record ₹45.50" }));

    await waitFor(() => expect(sent("POST", CASH)).toHaveLength(1));
    expect(sent("POST", CASH)[0].body).toEqual({ amountPaise: 4550 });
    expect(await screen.findByText("Cash payment recorded")).toBeInTheDocument();
    // The payments ledger lists cash entries too.
    expect(invalidate).toHaveBeenCalledWith({ queryKey: ["ledger"] });
  });

  it("does not record more than is due", async () => {
    const { user, dialog } = await openRecordCash();
    const amount = within(dialog).getByLabelText("Amount received (₹)");
    await user.clear(amount);
    await user.type(amount, "61");
    expect(within(dialog).getByText("Enter an amount up to ₹60.")).toBeInTheDocument();
    expect(within(dialog).getByRole("button", { name: "Record payment" })).toBeDisabled();
  });

  it("shows the API's refusal", async () => {
    onApi("POST /v1/admin/orders/:id/payments/cash", apiError(409, "ALREADY_PAID", "This order is already fully paid."));
    const { user, dialog } = await openRecordCash();
    await user.click(within(dialog).getByRole("button", { name: "Record ₹60" }));
    expect(await screen.findByText("This order is already fully paid.")).toBeInTheDocument();
  });

  it("records the payment once when the button is pressed twice", async () => {
    const reply = held({ body: due });
    onApi("POST /v1/admin/orders/:id/payments/cash", reply.handler);
    const { user, dialog } = await openRecordCash();
    const button = within(dialog).getByRole("button", { name: "Record ₹60" });
    await user.click(button);
    await user.click(button);
    expect(button).toBeDisabled();
    reply.release();
    await waitFor(() => expect(screen.queryByRole("dialog")).not.toBeInTheDocument());
    expect(sent("POST", CASH)).toHaveLength(1);
  });
});

describe("payments card: pay after delivery", () => {
  const upi = (over = {}) => makePayment({ id: "pay_upi", provider: "UPI_SHOP", status: "CREATED", amountPaise: 6000, razorpayPaymentId: null, reference: "UTR12345678", ...over });
  const owing = makeOrder({ status: "DELIVERED", dueState: "DUE_AFTER_DELIVERY", amountDuePaise: 6000 });

  it("shows the due state", async () => {
    onApi("GET /v1/admin/orders/:id/payments", { body: [] });
    renderWithApi(<PaymentsCard order={owing} />);
    expect(screen.getByText("Due after delivery")).toBeInTheDocument();
  });

  it("shows a waived order's waiver and no Record cash button", async () => {
    onApi("GET /v1/admin/orders/:id/payments", { body: [] });
    renderWithApi(<PaymentsCard order={makeOrder({ ...owing, duesWaivedAt: "2026-12-05T10:00:00.000Z", duesWaivedReason: "Paid by phone" })} />);
    expect(screen.getByText(/Dues waived 5 Dec 2026: “Paid by phone”/)).toBeInTheDocument();
    expect(screen.queryByRole("button", { name: "Record cash" })).not.toBeInTheDocument();
  });

  it("lists a pending shop-QR payment with its reference and confirms it", async () => {
    onApi("GET /v1/admin/orders/:id/payments", { body: [upi()] });
    onApi("POST /v1/admin/payments/:id/confirm-upi", { body: upi({ status: "CAPTURED" }) });
    const { user } = renderWithApi(<PaymentsCard order={owing} />);
    expect(await screen.findByText(/Ref UTR12345678/)).toBeInTheDocument();
    expect(screen.getByText("UPI to the shop QR")).toBeInTheDocument();
    expect(screen.getByText("Waiting for you to confirm")).toBeInTheDocument();
    await user.click(screen.getByRole("button", { name: "Confirm UPI" }));
    await waitFor(() => expect(sent("POST", "/v1/admin/payments/pay_upi/confirm-upi")).toHaveLength(1));
    expect(await screen.findByText("Confirmed ₹60 UPI on ID-1001")).toBeInTheDocument();
  });

  it("rejects a pending shop-QR payment with a reason", async () => {
    onApi("GET /v1/admin/orders/:id/payments", { body: [upi()] });
    onApi("POST /v1/admin/payments/:id/reject-upi", { body: upi({ status: "FAILED" }) });
    const { user } = renderWithApi(<PaymentsCard order={owing} />);
    await user.click(await screen.findByRole("button", { name: "Reject UPI" }));
    const dialog = await screen.findByRole("dialog", { name: /Reject the UPI payment/ });
    await user.type(within(dialog).getByLabelText("Reason for rejecting"), "Nothing arrived");
    await user.click(within(dialog).getByRole("button", { name: "Reject payment" }));
    await waitFor(() => expect(sent("POST", "/v1/admin/payments/pay_upi/reject-upi")[0]?.body).toEqual({ reason: "Nothing arrived" }));
  });

  it("keeps a rejected shop-QR payment in the list with its reason, and no buttons", async () => {
    onApi("GET /v1/admin/orders/:id/payments", { body: [upi({ status: "FAILED", rejectedReason: "Nothing arrived" })] });
    renderWithApi(<PaymentsCard order={owing} />);
    expect(await screen.findByText("Rejected: Nothing arrived")).toBeInTheDocument();
    expect(screen.queryByRole("button", { name: "Confirm UPI" })).not.toBeInTheDocument();
  });
});
