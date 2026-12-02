import { screen, waitFor, within } from "@testing-library/react";
import { describe, expect, it } from "vitest";
import { apiError, held, onApi, sent } from "@/test/api";
import { makeOrder } from "@/test/fixtures";
import { renderWithApi } from "@/test/render";
import { OrderActions } from "./order-actions";

const STATUS = "/v1/admin/orders/ord_1/status";

function stubStatus(reply: Parameters<typeof onApi>[1] = { body: makeOrder() }) {
  onApi("POST /v1/admin/orders/:id/status", reply);
}

async function openDelivered(order = makeOrder({ status: "OUT_FOR_DELIVERY", allowedNextStatuses: ["DELIVERED"], amountDuePaise: 0 })) {
  const view = renderWithApi(<OrderActions order={order} />);
  await view.user.click(screen.getByRole("button", { name: "Mark delivered" }));
  const dialog = await screen.findByRole("alertdialog", { name: "Mark as delivered?" });
  return { ...view, dialog, confirm: within(dialog).getByRole("button", { name: "Mark delivered" }) };
}

describe("order actions", () => {
  it("shows only the forward steps the API allows, plus Cancel", () => {
    renderWithApi(<OrderActions order={makeOrder({ status: "PICKUP_ASSIGNED", allowedNextStatuses: ["PICKED_UP", "PENDING", "CANCELLED"] })} />);
    expect(screen.getByRole("button", { name: "Mark picked up" })).toBeInTheDocument();
    expect(screen.getByRole("button", { name: "Cancel" })).toBeInTheDocument();
    expect(screen.queryByRole("button", { name: "Back to awaiting pickup" })).not.toBeInTheDocument();
  });

  it("moves the order forward with a single request even when clicked twice", async () => {
    const reply = held({ body: makeOrder({ status: "PICKED_UP" }) });
    stubStatus(reply.handler);
    const { user } = renderWithApi(<OrderActions order={makeOrder({ status: "PICKUP_ASSIGNED", allowedNextStatuses: ["PICKED_UP"] })} />);

    const button = screen.getByRole("button", { name: "Mark picked up" });
    await user.click(button);
    await user.click(button);
    expect(button).toBeDisabled();
    reply.release();

    expect(await screen.findByText("Order ID-1001 updated")).toBeInTheDocument();
    expect(sent("POST", STATUS)).toHaveLength(1);
    expect(sent("POST", STATUS)[0].body).toEqual({ status: "PICKED_UP" });
  });

  it("cancels with the reason and keeps the travel charge when asked", async () => {
    stubStatus();
    const { user } = renderWithApi(
      <OrderActions order={makeOrder({ status: "PICKUP_ASSIGNED", allowedNextStatuses: ["CANCELLED"], deliveryFeePaise: 4000 })} />,
    );
    await user.click(screen.getByRole("button", { name: "Cancel" }));
    const dialog = await screen.findByRole("alertdialog", { name: "Cancel order ID-1001?" });

    await user.type(within(dialog).getByLabelText("Reason"), "  Customer called to cancel ");
    await user.click(within(dialog).getByRole("checkbox", { name: /keep the travel charge/ }));
    expect(within(dialog).getByText(/₹40 stays with us/)).toBeInTheDocument();
    await user.click(within(dialog).getByRole("button", { name: "Cancel order" }));

    await waitFor(() => expect(sent("POST", STATUS)).toHaveLength(1));
    expect(sent("POST", STATUS)[0].body).toEqual({ status: "CANCELLED", note: "Customer called to cancel", keepTravelCharge: true });
    await waitFor(() => expect(screen.queryByRole("alertdialog")).not.toBeInTheDocument());
  });

  it("cancels without keepTravelCharge by default", async () => {
    stubStatus();
    const { user } = renderWithApi(
      <OrderActions order={makeOrder({ status: "PENDING", allowedNextStatuses: ["CANCELLED"], deliveryFeePaise: 4000 })} />,
    );
    await user.click(screen.getByRole("button", { name: "Cancel" }));
    await user.click(await screen.findByRole("button", { name: "Cancel order" }));
    await waitFor(() => expect(sent("POST", STATUS)).toHaveLength(1));
    expect(sent("POST", STATUS)[0].body).toEqual({ status: "CANCELLED" });
  });

  it("marks delivered with the customer's code", async () => {
    stubStatus();
    const { user, dialog, confirm } = await openDelivered();
    expect(confirm).toBeDisabled();

    await user.type(within(dialog).getByLabelText("Customer's delivery code"), "12a34");
    expect(within(dialog).getByLabelText("Customer's delivery code")).toHaveValue("1234");
    expect(within(dialog).queryByLabelText(/without code: reason/)).not.toBeInTheDocument();
    await user.click(confirm);

    await waitFor(() => expect(sent("POST", STATUS)).toHaveLength(1));
    expect(sent("POST", STATUS)[0].body).toEqual({ status: "DELIVERED", code: "1234" });
  });

  it("marks delivered without a code only with a reason, and records cash collected", async () => {
    stubStatus();
    const { user, dialog, confirm } = await openDelivered(
      makeOrder({ status: "OUT_FOR_DELIVERY", allowedNextStatuses: ["DELIVERED"], amountDuePaise: 6000 }),
    );
    expect(within(dialog).getByText("₹60 is still unpaid.")).toBeInTheDocument();

    await user.type(within(dialog).getByLabelText(/without code: reason/), "Confirmed by phone");
    expect(confirm).toBeDisabled(); // still has to say whether the cash was collected
    await user.click(within(dialog).getByRole("radio", { name: /Cash collected/ }));
    expect(confirm).toBeEnabled();
    await user.click(confirm);

    await waitFor(() => expect(sent("POST", STATUS)).toHaveLength(1));
    expect(sent("POST", STATUS)[0].body).toEqual({ status: "DELIVERED", collectedCash: true, reason: "Confirmed by phone" });
  });

  it("shows a wrong-code refusal and keeps the dialog open to retry", async () => {
    stubStatus(apiError(409, "DELIVERY_CODE_MISMATCH", "That delivery code is not right."));
    const { user, dialog, confirm } = await openDelivered();
    await user.type(within(dialog).getByLabelText("Customer's delivery code"), "9999");
    await user.click(confirm);

    expect(await screen.findByText("That delivery code is not right.")).toBeInTheDocument();
    expect(screen.getByRole("alertdialog", { name: "Mark as delivered?" })).toBeInTheDocument();
    expect(within(dialog).getByRole("button", { name: "Mark delivered" })).toBeEnabled();
  });

  it("sends one request when the confirm button is pressed twice", async () => {
    const reply = held({ body: makeOrder({ status: "DELIVERED" }) });
    stubStatus(reply.handler);
    const { user, dialog, confirm } = await openDelivered();
    await user.type(within(dialog).getByLabelText("Customer's delivery code"), "1234");
    await user.click(confirm);
    await user.click(confirm);
    expect(within(dialog).getByRole("button", { name: "Working…" })).toBeDisabled();
    reply.release();
    await waitFor(() => expect(screen.queryByRole("alertdialog")).not.toBeInTheDocument());
    expect(sent("POST", STATUS)).toHaveLength(1);
  });
});
