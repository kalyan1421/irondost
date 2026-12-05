import { screen, waitFor, within } from "@testing-library/react";
import { describe, expect, it, vi } from "vitest";
import type { CashHandover } from "@/lib/api/types";
import { apiError, onApi, sent } from "@/test/api";
import { renderWithApi } from "@/test/render";
import { HandoverCard } from "./handover-list";
import { ReceiveDialog } from "./receive-dialog";

const RECEIVE = "/v1/admin/cash-handovers/h1/receive";

function makeHandover(over: Partial<CashHandover> = {}): CashHandover {
  return {
    id: "h1",
    driver: { id: "drv_1", name: "Ravi Kumar", phone: "+919000000003" },
    businessDate: "2026-12-06",
    amountPaise: 16_350,
    status: "PENDING",
    method: "CASH",
    receivedAmountPaise: null,
    receivedAt: null,
    receivedBy: null,
    note: null,
    createdAt: "2026-12-06T14:00:00.000Z",
    collections: [
      { paymentId: "p1", orderId: "o1", orderNumber: "ID000101", amountPaise: 10_350, collectedAt: "2026-12-06T08:00:00.000Z" },
      { paymentId: "p2", orderId: "o2", orderNumber: "ID000102", amountPaise: 6_000, collectedAt: "2026-12-06T11:00:00.000Z" },
    ],
    ...over,
  };
}

describe("cash handover card", () => {
  it("shows the partner, amount and the orders it covers, with Mark received while pending", async () => {
    const onReceive = vi.fn();
    const { user } = renderWithApi(<HandoverCard handover={makeHandover()} onReceive={onReceive} />);
    expect(screen.getByText("Ravi Kumar")).toBeInTheDocument();
    expect(screen.getByText("₹163.50")).toBeInTheDocument();
    expect(screen.getByRole("link", { name: "ID000101" })).toHaveAttribute("href", "/orders/o1");
    expect(screen.getByText("Waiting to be counted")).toBeInTheDocument();
    await user.click(screen.getByRole("button", { name: "Mark received" }));
    expect(onReceive).toHaveBeenCalledWith(expect.objectContaining({ id: "h1" }));
  });

  it("shows both figures on a disputed handover, and no button", () => {
    renderWithApi(
      <HandoverCard
        handover={makeHandover({ status: "DISPUTED", receivedAmountPaise: 16_000, receivedBy: { id: "a1", name: "Owner" }, receivedAt: "2026-12-06T15:00:00.000Z", note: "Short" })}
        onReceive={vi.fn()}
      />,
    );
    expect(screen.getByText("Disputed")).toBeInTheDocument();
    expect(screen.getByText("₹3.50 short")).toBeInTheDocument();
    expect(screen.getByText("Partner claimed ₹163.50, counted ₹160")).toBeInTheDocument();
    expect(screen.getByText(/by Owner · Short/)).toBeInTheDocument();
    expect(screen.queryByRole("button", { name: "Mark received" })).not.toBeInTheDocument();
  });
});

describe("handover method", () => {
  it("says whether the partner handed over cash or sent UPI", () => {
    const { rerender } = renderWithApi(<HandoverCard handover={makeHandover()} />);
    expect(screen.getByText("Cash")).toBeInTheDocument();
    rerender(<HandoverCard handover={makeHandover({ method: "UPI" })} />);
    expect(screen.getByText("UPI transfer")).toBeInTheDocument();
  });

  it("tells staff to check the shop account for a UPI handover", () => {
    renderWithApi(<ReceiveDialog handover={makeHandover({ method: "UPI" })} onClose={vi.fn()} />);
    expect(screen.getByText(/sent this by UPI. Check the shop account/)).toBeInTheDocument();
  });
});

describe("receive dialog", () => {
  it("prefills the handed-over amount and marks it received", async () => {
    onApi("POST /v1/admin/cash-handovers/:id/receive", { body: makeHandover({ status: "RECEIVED", receivedAmountPaise: 16_350 }) });
    const onClose = vi.fn();
    const { user } = renderWithApi(<ReceiveDialog handover={makeHandover()} onClose={onClose} />);
    const dialog = screen.getByRole("dialog", { name: "Mark ₹163.50 received" });
    expect(within(dialog).getByLabelText("Amount received (₹)")).toHaveValue("163.50");
    await user.type(within(dialog).getByLabelText(/Note/), "Counted at the counter");
    await user.click(within(dialog).getByRole("button", { name: "Mark received" }));

    await waitFor(() => expect(sent("POST", RECEIVE)).toHaveLength(1));
    expect(sent("POST", RECEIVE)[0].body).toEqual({ receivedAmountPaise: 16_350, note: "Counted at the counter" });
    expect(await screen.findByText("Received ₹163.50 from Ravi Kumar")).toBeInTheDocument();
    expect(onClose).toHaveBeenCalled();
  });

  it("a different amount is marked disputed, after saying so", async () => {
    onApi("POST /v1/admin/cash-handovers/:id/receive", { body: makeHandover({ status: "DISPUTED", receivedAmountPaise: 16_000 }) });
    const { user } = renderWithApi(<ReceiveDialog handover={makeHandover()} onClose={vi.fn()} />);
    const amount = screen.getByLabelText("Amount received (₹)");
    await user.clear(amount);
    await user.type(amount, "160");
    expect(screen.getByText("Handed over ₹163.50, counted ₹160: this will be marked disputed.")).toBeInTheDocument();
    await user.click(screen.getByRole("button", { name: "Mark disputed" }));
    await waitFor(() => expect(sent("POST", RECEIVE)[0]?.body).toEqual({ receivedAmountPaise: 16_000 }));
    expect(await screen.findByText(/Marked disputed: counted ₹160 of ₹163.50/)).toBeInTheDocument();
  });

  it("refuses an amount that is not money, and shows the API's refusal", async () => {
    onApi("POST /v1/admin/cash-handovers/:id/receive", apiError(409, "ALREADY_DECIDED", "This handover was already marked by staff."));
    const { user } = renderWithApi(<ReceiveDialog handover={makeHandover()} onClose={vi.fn()} />);
    const amount = screen.getByLabelText("Amount received (₹)");
    await user.clear(amount);
    await user.type(amount, "12.345");
    expect(screen.getByText("Enter an amount in rupees, like 1250 or 1250.50.")).toBeInTheDocument();
    expect(screen.getByRole("button", { name: "Mark received" })).toBeDisabled();
    await user.clear(amount);
    await user.type(amount, "163.50");
    await user.click(screen.getByRole("button", { name: "Mark received" }));
    expect(await screen.findByText("This handover was already marked by staff.")).toBeInTheDocument();
  });
});
